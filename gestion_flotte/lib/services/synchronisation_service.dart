import 'package:cloud_firestore/cloud_firestore.dart';

import '../database/database_helper.dart';
import 'firebase_service.dart';

class SynchronisationService {
  static final SynchronisationService instance = SynchronisationService._();

  SynchronisationService._();

  // Synchroniser les stations locales vers Firebase
  Future<int> synchroniserStations() async {
    final db = await DatabaseHelper.instance.database;

    // Récupérer les stations qui attendent une synchronisation
    final stations = await db.query(
      'stations',
      where: 'statut_sync = ?',
      whereArgs: ['a_synchroniser'],
    );

    int nombreSynchronise = 0;

    for (final station in stations) {
      final syncId = station['sync_id'] as String;

      // Envoyer la station vers Firestore
      await FirebaseService.instance.collection('stations').doc(syncId).set({
        'sync_id': syncId,
        'nom': station['nom'],
        'adresse': station['adresse'],
        'localisation': station['localisation'],
        'contact': station['contact'],
        'active': station['active'] == 1,
        'date_modification': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Marquer la station comme synchronisée dans SQLite
      await db.update(
        'stations',
        {'statut_sync': 'synchronise'},
        where: 'id = ?',
        whereArgs: [station['id']],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }
}
