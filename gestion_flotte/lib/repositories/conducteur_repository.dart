import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/conducteur.dart';

class ConducteurRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // 1. Ajouter un conducteur
  Future<int> ajouterConducteur(Conducteur conducteur) async {
    final db = await _databaseHelper.database;

    final donnees = conducteur.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.insert(
      'conducteurs',
      donnees,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // 2. Récupérer tous les conducteurs
  Future<List<Conducteur>> obtenirConducteurs() async {
    final db = await _databaseHelper.database;

    final resultats = await db.query('conducteurs', orderBy: 'nom ASC');

    return resultats.map((map) => Conducteur.fromMap(map)).toList();
  }

  // 3. Rechercher un conducteur par son identifiant
  Future<Conducteur?> obtenirConducteurParId(int id) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'conducteurs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return Conducteur.fromMap(resultats.first);
  }

  // 4. Rechercher un conducteur par son nom
  Future<List<Conducteur>> rechercherConducteur(String nom) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'conducteurs',
      where: 'nom LIKE ? OR prenom LIKE ?',
      whereArgs: ['%$nom%', '%$nom%'],
    );

    return resultats.map((map) => Conducteur.fromMap(map)).toList();
  }

  // 5. Modifier un conducteur
  Future<int> modifierConducteur(Conducteur conducteur) async {
    if (conducteur.id == null) {
      throw ArgumentError(
        'Impossible de modifier un conducteur sans identifiant.',
      );
    }

    final db = await _databaseHelper.database;

    final donnees = conducteur.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.update(
      'conducteurs',
      donnees,
      where: 'id = ?',
      whereArgs: [conducteur.id],
    );
  }

  // 6. Supprimer un conducteur
  Future<int> supprimerConducteur(int id) async {
    final db = await _databaseHelper.database;

    final affectations = await db.query(
      'affectations',
      where: 'conducteur_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    final bons = await db.query(
      'bons_carburant',
      where: 'conducteur_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (affectations.isNotEmpty || bons.isNotEmpty) {
      throw StateError(
        'Ce conducteur possède un historique. '
        'Sa suppression est impossible.',
      );
    }

    return await db.delete('conducteurs', where: 'id = ?', whereArgs: [id]);
  }
}
