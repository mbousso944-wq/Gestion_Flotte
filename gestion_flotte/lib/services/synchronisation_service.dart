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

  // Synchroniser les véhicules locaux vers Firebase
  Future<int> synchroniserVehicules() async {
    final db = await DatabaseHelper.instance.database;

    // Récupérer les véhicules en attente
    final vehicules = await db.query(
      'vehicules',
      where: 'statut_sync = ?',
      whereArgs: ['a_synchroniser'],
    );

    int nombreSynchronise = 0;

    for (final vehicule in vehicules) {
      final syncId = vehicule['sync_id'] as String;

      // Envoyer le véhicule vers Firestore
      await FirebaseService.instance.collection('vehicules').doc(syncId).set({
        'sync_id': syncId,
        'immatriculation': vehicule['immatriculation'],
        'marque': vehicule['marque'],
        'modele': vehicule['modele'],
        'type': vehicule['type'],
        'carburant': vehicule['carburant'],
        'capacite_reservoir': vehicule['capacite_reservoir'],
        'kilometrage': vehicule['kilometrage'],
        'etat': vehicule['etat'],
        'date_modification': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Marquer le véhicule comme synchronisé dans SQLite
      await db.update(
        'vehicules',
        {'statut_sync': 'synchronise'},
        where: 'id = ?',
        whereArgs: [vehicule['id']],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }

  Future<int> synchroniserConducteurs() async {
    final db = await DatabaseHelper.instance.database;

    final conducteurs = await db.query(
      'conducteurs',
      where: 'statut_sync = ?',
      whereArgs: ['a_synchroniser'],
    );

    int nombreSynchronise = 0;

    for (final conducteur in conducteurs) {
      final syncId = conducteur['sync_id'] as String;

      await FirebaseService.instance.collection('conducteurs').doc(syncId).set({
        'sync_id': syncId,
        'user_id': conducteur['user_id'],
        'nom': conducteur['nom'],
        'prenom': conducteur['prenom'],
        'telephone': conducteur['telephone'],
        'email': conducteur['email'],
        'numero_permis': conducteur['numero_permis'],
        'date_modification': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await db.update(
        'conducteurs',
        {'statut_sync': 'synchronise'},
        where: 'sync_id = ?',
        whereArgs: [syncId],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }

  Future<int> synchroniserBons() async {
    final db = await DatabaseHelper.instance.database;

    final bons = await db.query(
      'bons_carburant',
      where: 'statut_sync = ?',
      whereArgs: ['a_synchroniser'],
    );

    int nombreSynchronise = 0;

    for (final bon in bons) {
      // Récupérer les identifiants uniques des références
      final stations = await db.query(
        'stations',
        columns: ['sync_id'],
        where: 'id = ?',
        whereArgs: [bon['station_id']],
        limit: 1,
      );

      final conducteurs = await db.query(
        'conducteurs',
        columns: ['sync_id'],
        where: 'id = ?',
        whereArgs: [bon['conducteur_id']],
        limit: 1,
      );

      final vehicules = await db.query(
        'vehicules',
        columns: ['sync_id'],
        where: 'id = ?',
        whereArgs: [bon['vehicule_id']],
        limit: 1,
      );

      if (stations.isEmpty || conducteurs.isEmpty || vehicules.isEmpty) {
        throw StateError(
          'Station, conducteur ou véhicule introuvable pour ce bon.',
        );
      }

      final syncId = bon['sync_id'] as String;

      // Préparer les données pour Firestore
      final donnees = {
        'sync_id': syncId,
        'numero_bon': bon['numero_bon'],
        'station_sync_id': stations.first['sync_id'],
        'conducteur_sync_id': conducteurs.first['sync_id'],
        'vehicule_sync_id': vehicules.first['sync_id'],
        'date_heure': bon['date_heure'],
        'kilometrage': bon['kilometrage'],
        'type_carburant': bon['type_carburant'],
        'litres': bon['litres'],
        'prix_unitaire': bon['prix_unitaire'],
        'montant_total': bon['montant_total'],
        'statut': bon['statut'],
        'chemin_image': bon['chemin_image'],
        'image_url': bon['image_url'],
        'date_modification': FieldValue.serverTimestamp(),
      };

      await FirebaseService.instance
          .collection('bons_carburant')
          .doc(syncId)
          .set(donnees, SetOptions(merge: true));

      await db.update(
        'bons_carburant',
        {'statut_sync': 'synchronise'},
        where: 'id = ?',
        whereArgs: [bon['id']],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }

  Future<int> synchroniserAffectations() async {
    final db = await DatabaseHelper.instance.database;

    final affectations = await db.query(
      'affectations',
      where: 'statut_sync = ?',
      whereArgs: ['a_synchroniser'],
    );

    int nombreSynchronise = 0;

    for (final affectation in affectations) {
      // Récupérer le conducteur associé
      final conducteurs = await db.query(
        'conducteurs',
        columns: ['sync_id'],
        where: 'id = ?',
        whereArgs: [affectation['conducteur_id']],
        limit: 1,
      );

      // Récupérer le véhicule associé
      final vehicules = await db.query(
        'vehicules',
        columns: ['sync_id'],
        where: 'id = ?',
        whereArgs: [affectation['vehicule_id']],
        limit: 1,
      );

      if (conducteurs.isEmpty || vehicules.isEmpty) {
        throw StateError(
          'Conducteur ou véhicule introuvable pour cette affectation.',
        );
      }

      final syncId = affectation['sync_id'] as String;

      await FirebaseService.instance.collection('affectations').doc(syncId).set(
        {
          'sync_id': syncId,
          'conducteur_sync_id': conducteurs.first['sync_id'],
          'vehicule_sync_id': vehicules.first['sync_id'],
          'date_debut': affectation['date_debut'],
          'date_fin': affectation['date_fin'],
          'date_modification': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await db.update(
        'affectations',
        {'statut_sync': 'synchronise'},
        where: 'id = ?',
        whereArgs: [affectation['id']],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }

  Future<Map<String, int>> synchroniserTout() async {
    final stations = await synchroniserStations();
    final vehicules = await synchroniserVehicules();
    final conducteurs = await synchroniserConducteurs();
    final bons = await synchroniserBons();

    return {
      'stations': stations,
      'vehicules': vehicules,
      'conducteurs': conducteurs,
      'bons': bons,
    };
  }
}
