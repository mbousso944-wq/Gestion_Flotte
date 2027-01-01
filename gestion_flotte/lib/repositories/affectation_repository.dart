import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/affectation.dart';

class AffectationRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // 1. Ajouter une affectation
  Future<int> ajouterAffectation(Affectation affectation) async {
    final db = await _databaseHelper.database;

    return await db.transaction((txn) async {
      // V├®rifier si le conducteur poss├¿de d├®j├á une affectation active.
      final affectationConducteur = await txn.query(
        'affectations',
        where: 'conducteur_id = ? AND date_fin IS NULL',
        whereArgs: [affectation.conducteurId],
        limit: 1,
      );

      if (affectationConducteur.isNotEmpty) {
        throw StateError('Ce conducteur poss├¿de d├®j├á une affectation active.');
      }

      // V├®rifier si le v├®hicule est d├®j├á affect├®.
      final affectationVehicule = await txn.query(
        'affectations',
        where: 'vehicule_id = ? AND date_fin IS NULL',
        whereArgs: [affectation.vehiculeId],
        limit: 1,
      );

      if (affectationVehicule.isNotEmpty) {
        throw StateError('Ce v├®hicule poss├¿de d├®j├á un conducteur.');
      }

      final donnees = affectation.toMap();
      donnees.remove('id');
      donnees['statut_sync'] = 'a_synchroniser';

      return await txn.insert(
        'affectations',
        donnees,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    });
  }

  // 2. R├®cup├®rer toutes les affectations
  Future<List<Affectation>> obtenirAffectations() async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'affectations',
      orderBy: 'date_debut DESC',
    );

    return resultats.map((map) => Affectation.fromMap(map)).toList();
  }

  // 3. R├®cup├®rer les affectations d'un conducteur
  Future<List<Affectation>> obtenirAffectationsParConducteur(
    int conducteurId,
  ) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'affectations',
      where: 'conducteur_id = ?',
      whereArgs: [conducteurId],
    );

    return resultats.map((map) => Affectation.fromMap(map)).toList();
  }

  // 4. R├®cup├®rer les affectations d'un v├®hicule
  Future<List<Affectation>> obtenirAffectationsParVehicule(
    int vehiculeId,
  ) async {
    final db = await _databaseHelper.database;

    final resultats = await db.query(
      'affectations',
      where: 'vehicule_id = ?',
      whereArgs: [vehiculeId],
    );

    return resultats.map((map) => Affectation.fromMap(map)).toList();
  }

  // 5. Terminer une affectation
  Future<int> terminerAffectation(int id, String dateFin) async {
    final db = await _databaseHelper.database;

    return await db.update(
      'affectations',
      {'date_fin': dateFin, 'statut_sync': 'a_synchroniser'},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
