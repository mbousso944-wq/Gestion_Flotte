import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/vehicule.dart';

class VehiculeRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // 1. Ajouter un véhicule
  Future<int> ajouterVehicule(Vehicule vehicule) async {
    final db = await _databaseHelper.database;

    final donnees = vehicule.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.insert(
      'vehicules',
      donnees,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // 2. Récupérer tous les véhicules
  Future<List<Vehicule>> obtenirVehicules() async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'vehicules',
      orderBy: 'immatriculation ASC',
    );

    return resultats.map((map) => Vehicule.fromMap(map)).toList();
  }

  // 3. Récupérer un véhicule par son identifiant
  Future<Vehicule?> obtenirVehiculeParId(int id) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'vehicules',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return Vehicule.fromMap(resultats.first);
  }

  // 4. Rechercher un véhicule par immatriculation
  Future<Vehicule?> rechercherParImmatriculation(String immatriculation) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'vehicules',
      where: 'immatriculation = ?',
      whereArgs: [immatriculation],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return Vehicule.fromMap(resultats.first);
  }

  // 5. Modifier un véhicule
  Future<int> modifierVehicule(Vehicule vehicule) async {
    if (vehicule.id == null) {
      throw ArgumentError(
        'Impossible de modifier un véhicule sans identifiant.',
      );
    }

    final db = await _databaseHelper.database;

    final donnees = vehicule.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.update(
      'vehicules',
      donnees,
      where: 'id = ?',
      whereArgs: [vehicule.id],
    );
  }

  // 6. Supprimer un véhicule
  Future<int> supprimerVehicule(int id) async {
    final db = await _databaseHelper.database;

    // Vérifier si le véhicule possède des affectations
    final affectations = await db.query(
      'affectations',
      where: 'vehicule_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    // Vérifier si le véhicule possède des bons
    final bons = await db.query(
      'bons_carburant',
      where: 'vehicule_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (affectations.isNotEmpty || bons.isNotEmpty) {
      throw StateError(
        'Ce véhicule possède un historique. '
        'Sa suppression est impossible.',
      );
    }

    return await db.delete('vehicules', where: 'id = ?', whereArgs: [id]);
  }
}
