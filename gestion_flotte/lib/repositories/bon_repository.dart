import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/bon_carburant.dart';

class BonRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // 1. Ajouter un bon de carburant
  Future<int> ajouterBon(BonCarburant bon) async {
    final db = await _databaseHelper.database;

    final donnees = bon.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.insert(
      'bons_carburant',
      donnees,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // 2. Récupérer tous les bons
  Future<List<BonCarburant>> obtenirBons() async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'bons_carburant',
      orderBy: 'date_heure DESC',
    );

    return resultats.map((map) => BonCarburant.fromMap(map)).toList();
  }

  // 3. Récupérer un bon par son identifiant
  Future<BonCarburant?> obtenirBonParId(int id) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'bons_carburant',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return BonCarburant.fromMap(resultats.first);
  }

  // 4. Rechercher un bon par son numéro
  Future<BonCarburant?> rechercherParNumero(String numeroBon) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'bons_carburant',
      where: 'numero_bon = ?',
      whereArgs: [numeroBon],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return BonCarburant.fromMap(resultats.first);
  }

  // 5. Filtrer les bons
  Future<List<BonCarburant>> filtrerBons({
    int? vehiculeId,
    int? conducteurId,
    int? stationId,
    String? statut,
    String? dateDebut,
    String? dateFin,
  }) async {
    final db = await _databaseHelper.database;

    final conditions = <String>[];
    final arguments = <dynamic>[];

    if (vehiculeId != null) {
      conditions.add('vehicule_id = ?');
      arguments.add(vehiculeId);
    }

    if (conducteurId != null) {
      conditions.add('conducteur_id = ?');
      arguments.add(conducteurId);
    }

    if (stationId != null) {
      conditions.add('station_id = ?');
      arguments.add(stationId);
    }

    if (statut != null) {
      conditions.add('statut = ?');
      arguments.add(statut);
    }

    if (dateDebut != null) {
      conditions.add('date_heure >= ?');
      arguments.add(dateDebut);
    }

    if (dateFin != null) {
      conditions.add('date_heure <= ?');
      arguments.add(dateFin);
    }

    final resultats = await db.query(
      'bons_carburant',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: arguments.isEmpty ? null : arguments,
      orderBy: 'date_heure DESC',
    );

    return resultats.map((map) => BonCarburant.fromMap(map)).toList();
  }

  // 6. Modifier un bon
  Future<int> modifierBon(BonCarburant bon) async {
    if (bon.id == null) {
      throw ArgumentError('Impossible de modifier un bon sans identifiant.');
    }

    final db = await _databaseHelper.database;

    final donnees = bon.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.update(
      'bons_carburant',
      donnees,
      where: 'id = ?',
      whereArgs: [bon.id],
    );
  }

  // 7. Modifier le statut d'un bon
  Future<int> modifierStatut(int id, String nouveauStatut) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'bons_carburant',
      {'statut': nouveauStatut, 'statut_sync': 'a_synchroniser'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 8. Vérifier si un bon identique existe déjà (anti-doublon)
  Future<bool> existeDoublon({
    String? numeroBon,
    required int stationId,
    required int vehiculeId,
    required int conducteurId,
    required String dateHeure,
    required double kilometrage,
    required double litres,
    required double prixUnitaire,
    int? exclureId,
  }) async {
    final db = await _databaseHelper.database;

    // 1. Vérification par numéro de bon (si renseigné)
    if (numeroBon != null && numeroBon.trim().isNotEmpty) {
      final numeroNormalise = numeroBon.trim().toUpperCase();
      final resultatsNumero = await db.query(
        'bons_carburant',
        columns: ['id'],
        where: exclureId == null
            ? 'UPPER(numero_bon) = ?'
            : 'UPPER(numero_bon) = ? AND id != ?',
        whereArgs: exclureId == null
            ? [numeroNormalise]
            : [numeroNormalise, exclureId],
        limit: 1,
      );

      if (resultatsNumero.isNotEmpty) {
        return true;
      }
    }

    // 2. Vérification sur les données clés (même jour, station, véhicule, litres, prix, km)
    final jour = dateHeure.length >= 10
        ? dateHeure.substring(0, 10)
        : dateHeure;
    final whereClause = exclureId == null
        ? 'station_id = ? AND vehicule_id = ? AND conducteur_id = ? AND date_heure LIKE ? AND kilometrage = ? AND litres = ? AND prix_unitaire = ?'
        : 'station_id = ? AND vehicule_id = ? AND conducteur_id = ? AND date_heure LIKE ? AND kilometrage = ? AND litres = ? AND prix_unitaire = ? AND id != ?';
    final whereArgs = <dynamic>[
      stationId,
      vehiculeId,
      conducteurId,
      '$jour%',
      kilometrage,
      litres,
      prixUnitaire,
      ?exclureId,
    ];

    final resultatsDonnees = await db.query(
      'bons_carburant',
      columns: ['id'],
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );

    return resultatsDonnees.isNotEmpty;
  }

  // 9. Récupérer le kilométrage maximal déjà enregistré pour un véhicule
  Future<double?> obtenirDernierKilometrageVehicule(
    int vehiculeId, {
    int? exclureBonId,
  }) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'bons_carburant',
      columns: ['kilometrage'],
      where: exclureBonId == null
          ? 'vehicule_id = ?'
          : 'vehicule_id = ? AND id != ?',
      whereArgs: exclureBonId == null
          ? [vehiculeId]
          : [vehiculeId, exclureBonId],
      orderBy: 'kilometrage DESC',
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return (resultats.first['kilometrage'] as num).toDouble();
  }

  // 10. Supprimer un bon
  Future<int> supprimerBon(int id) async {
    final db = await _databaseHelper.database;

    return await db.delete('bons_carburant', where: 'id = ?', whereArgs: [id]);
  }
}
