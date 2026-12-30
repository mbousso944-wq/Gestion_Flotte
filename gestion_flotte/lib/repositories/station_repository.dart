import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/station.dart';

class StationRepository {
  // Accès à la base de données
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // 1. Ajouter une station
  Future<int> ajouterStation(Station station) async {
    final db = await _databaseHelper.database;

    final donnees = station.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.insert(
      'stations',
      donnees,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // 2. Récupérer toutes les stations
  Future<List<Station>> obtenirStations({bool inclureInactives = true}) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'stations',
      where: inclureInactives ? null : 'active = ?',
      whereArgs: inclureInactives ? null : [1],
      orderBy: 'nom ASC',
    );

    return resultats.map((map) => Station.fromMap(map)).toList();
  }

  // 3. Récupérer une station par son identifiant
  Future<Station?> obtenirStationParId(int id) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'stations',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (resultats.isEmpty) {
      return null;
    }

    return Station.fromMap(resultats.first);
  }

  // 4. Modifier une station
  Future<int> modifierStation(Station station) async {
    if (station.id == null) {
      throw ArgumentError(
        'Impossible de modifier une station sans identifiant.',
      );
    }

    final db = await _databaseHelper.database;

    final donnees = station.toMap();

    donnees.remove('id');
    donnees['statut_sync'] = 'a_synchroniser';

    return await db.update(
      'stations',
      donnees,
      where: 'id = ?',
      whereArgs: [station.id],
    );
  }

  // 5. Désactiver une station
  Future<int> desactiverStation(int id) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'stations',
      {'active': 0, 'statut_sync': 'a_synchroniser'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 6. Réactiver une station
  Future<int> reactiverStation(int id) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'stations',
      {'active': 1, 'statut_sync': 'a_synchroniser'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
