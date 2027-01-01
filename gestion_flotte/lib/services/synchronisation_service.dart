import 'dart:io';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;

import '../database/database_helper.dart';
import 'firebase_service.dart';

class SynchronisationService {
  static final SynchronisationService instance = SynchronisationService._();

  SynchronisationService._();

  Future<void> _fileAttente = Future<void>.value();

  Future<T> _executerEnSerie<T>(Future<T> Function() operation) async {
    final precedent = _fileAttente;
    final suivant = Completer<void>();
    _fileAttente = suivant.future;
    await precedent;
    try {
      return await operation();
    } finally {
      suivant.complete();
    }
  }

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

  Future<int> synchroniserConducteurs({int? conducteurId}) async {
    final db = await DatabaseHelper.instance.database;

    final conducteurs = await db.query(
      'conducteurs',
      where: conducteurId == null
          ? 'statut_sync = ?'
          : 'statut_sync = ? AND id = ?',
      whereArgs: conducteurId == null
          ? ['a_synchroniser']
          : ['a_synchroniser', conducteurId],
    );

    int nombreSynchronise = 0;

    for (final conducteur in conducteurs) {
      final syncId = conducteur['sync_id'] as String;

      await FirebaseService.instance.collection('conducteurs').doc(syncId).set({
        'sync_id': syncId,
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
        where: 'id = ?',
        whereArgs: [conducteur['id']],
      );

      nombreSynchronise++;
    }

    return nombreSynchronise;
  }

  Future<int> synchroniserBons({int? conducteurId}) async {
    final db = await DatabaseHelper.instance.database;

    final bons = await db.query(
      'bons_carburant',
      where: conducteurId == null
          ? 'statut_sync = ?'
          : 'statut_sync = ? AND conducteur_id = ?',
      whereArgs: conducteurId == null
          ? ['a_synchroniser']
          : ['a_synchroniser', conducteurId],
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
      final conducteurSyncId = conducteurs.first['sync_id'] as String;
      final cheminImage = bon['chemin_image'] as String?;
      var imageUrl = bon['image_url'] as String?;

      if (cheminImage != null && cheminImage.trim().isNotEmpty) {
        final fichierImage = File(cheminImage);
        if (await fichierImage.exists()) {
          final extension = p.extension(cheminImage).toLowerCase();
          final typeContenu = switch (extension) {
            '.jpg' || '.jpeg' => 'image/jpeg',
            '.png' => 'image/png',
            '.webp' => 'image/webp',
            '.heic' => 'image/heic',
            '.heif' => 'image/heif',
            _ => throw StateError(
              'Format de photo non pris en charge pour le bon $syncId.',
            ),
          };

          final referenceImage = FirebaseStorage.instance
              .ref()
              .child('bons')
              .child(conducteurSyncId)
              .child(syncId);
          final televersement = await referenceImage.putFile(
            fichierImage,
            SettableMetadata(contentType: typeContenu),
          );
          imageUrl = await televersement.ref.getDownloadURL();

          await db.update(
            'bons_carburant',
            {'image_url': imageUrl},
            where: 'id = ?',
            whereArgs: [bon['id']],
          );
        } else if (imageUrl == null || imageUrl.trim().isEmpty) {
          throw StateError(
            'Photo locale introuvable pour le bon $syncId ; '
            'le bon reste à synchroniser.',
          );
        }
      }

      // Préparer les données pour Firestore
      final donnees = {
        'sync_id': syncId,
        'numero_bon': bon['numero_bon'],
        'station_sync_id': stations.first['sync_id'],
        'conducteur_sync_id': conducteurSyncId,
        'vehicule_sync_id': vehicules.first['sync_id'],
        'date_heure': bon['date_heure'],
        'kilometrage': bon['kilometrage'],
        'type_carburant': bon['type_carburant'],
        'litres': bon['litres'],
        'prix_unitaire': bon['prix_unitaire'],
        'montant_total': bon['montant_total'],
        'statut': bon['statut'],
        'chemin_image': null,
        'image_url': imageUrl,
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

  /// Synchronise les données locales vers Firestore (envoi) puis récupère les mises à jour distantes.
  Future<Map<String, int>> synchroniserTout({
    bool recupererDepuisFirestore = true,
  }) => _executerEnSerie(() async {
    final stations = await synchroniserStations();
    final vehicules = await synchroniserVehicules();
    final conducteurs = await synchroniserConducteurs();
    final affectations = await synchroniserAffectations();
    final bons = await synchroniserBons();

    int recuperes = 0;
    if (recupererDepuisFirestore) {
      recuperes = await recupererToutDepuisFirestore();
    }

    return {
      'stations': stations,
      'vehicules': vehicules,
      'conducteurs': conducteurs,
      'affectations': affectations,
      'bons': bons,
      'recuperes': recuperes,
    };
  });

  Future<Map<String, int>> synchroniserConducteur(int conducteurId) =>
      _executerEnSerie(() async {
        final conducteurs = await synchroniserConducteurs(
          conducteurId: conducteurId,
        );
        final bons = await synchroniserBons(conducteurId: conducteurId);
        return {'conducteurs': conducteurs, 'bons': bons};
      });

  /// Récupère les documents Firestore et les insère/met à jour dans SQLite
  /// sans jamais écraser une ligne locale encore marquée 'a_synchroniser'.
  Future<int> recupererToutDepuisFirestore() async {
    int total = 0;
    total += await _recupererStations();
    total += await _recupererVehicules();
    total += await _recupererConducteurs();
    total += await _recupererAffectations();
    total += await _recupererBons();
    return total;
  }

  Future<int> _recupererStations() async {
    final db = await DatabaseHelper.instance.database;
    final snapshot = await FirebaseService.instance
        .collection('stations')
        .get();
    int compteur = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final syncId = (data['sync_id'] as String?) ?? doc.id;
      final existantes = await db.query(
        'stations',
        where: 'sync_id = ?',
        whereArgs: [syncId],
        limit: 1,
      );

      if (existantes.isNotEmpty &&
          existantes.first['statut_sync'] == 'a_synchroniser') {
        continue;
      }

      final valeurs = {
        'sync_id': syncId,
        'nom': data['nom'] ?? 'Station',
        'adresse': data['adresse'],
        'localisation': data['localisation'],
        'contact': data['contact'],
        'active': (data['active'] == false) ? 0 : 1,
        'statut_sync': 'synchronise',
      };

      if (existantes.isEmpty) {
        await db.insert('stations', valeurs);
      } else {
        await db.update(
          'stations',
          valeurs,
          where: 'sync_id = ?',
          whereArgs: [syncId],
        );
      }
      compteur++;
    }
    return compteur;
  }

  Future<int> _recupererVehicules() async {
    final db = await DatabaseHelper.instance.database;
    final snapshot = await FirebaseService.instance
        .collection('vehicules')
        .get();
    int compteur = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final syncId = (data['sync_id'] as String?) ?? doc.id;
      final immatriculation = data['immatriculation'] as String?;
      if (immatriculation == null || immatriculation.trim().isEmpty) continue;

      final existants = await db.query(
        'vehicules',
        where: 'sync_id = ?',
        whereArgs: [syncId],
        limit: 1,
      );

      if (existants.isNotEmpty &&
          existants.first['statut_sync'] == 'a_synchroniser') {
        continue;
      }

      final valeurs = {
        'sync_id': syncId,
        'immatriculation': immatriculation,
        'marque': data['marque'] ?? '',
        'modele': data['modele'] ?? '',
        'type': data['type'] ?? 'Voiture',
        'carburant': data['carburant'] ?? 'Gasoil',
        'capacite_reservoir': ((data['capacite_reservoir'] as num?) ?? 50)
            .toDouble(),
        'kilometrage': ((data['kilometrage'] as num?) ?? 0).toDouble(),
        'etat': data['etat'] ?? 'Actif',
        'statut_sync': 'synchronise',
      };

      if (existants.isEmpty) {
        final memePlaque = await db.query(
          'vehicules',
          columns: ['id'],
          where: 'immatriculation = ?',
          whereArgs: [immatriculation],
          limit: 1,
        );
        if (memePlaque.isNotEmpty) continue;
        await db.insert('vehicules', valeurs);
      } else {
        await db.update(
          'vehicules',
          valeurs,
          where: 'sync_id = ?',
          whereArgs: [syncId],
        );
      }
      compteur++;
    }
    return compteur;
  }

  Future<int> _recupererConducteurs() async {
    final db = await DatabaseHelper.instance.database;
    final snapshot = await FirebaseService.instance
        .collection('conducteurs')
        .get();
    int compteur = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final syncId = (data['sync_id'] as String?) ?? doc.id;
      final existants = await db.query(
        'conducteurs',
        where: 'sync_id = ?',
        whereArgs: [syncId],
        limit: 1,
      );

      if (existants.isNotEmpty &&
          existants.first['statut_sync'] == 'a_synchroniser') {
        continue;
      }

      final valeurs = {
        'sync_id': syncId,
        'user_id': existants.isEmpty ? null : existants.first['user_id'],
        'nom': data['nom'] ?? '',
        'prenom': data['prenom'] ?? '',
        'telephone': data['telephone'] ?? '',
        'email': data['email'],
        'numero_permis': data['numero_permis'],
        'statut_sync': 'synchronise',
      };

      if (existants.isEmpty) {
        await db.insert('conducteurs', valeurs);
      } else {
        await db.update(
          'conducteurs',
          valeurs,
          where: 'sync_id = ?',
          whereArgs: [syncId],
        );
      }
      compteur++;
    }
    return compteur;
  }

  Future<int?> _trouverIdLocalParSyncId(
    dynamic db,
    String table,
    String? syncId,
  ) async {
    if (syncId == null || syncId.isEmpty) return null;
    final res = await db.query(
      table,
      columns: ['id'],
      where: 'sync_id = ?',
      whereArgs: [syncId],
      limit: 1,
    );
    if (res.isEmpty) return null;
    return res.first['id'] as int;
  }

  Future<int> _recupererAffectations() async {
    final db = await DatabaseHelper.instance.database;
    final snapshot = await FirebaseService.instance
        .collection('affectations')
        .get();
    int compteur = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final syncId = (data['sync_id'] as String?) ?? doc.id;
      final existantes = await db.query(
        'affectations',
        where: 'sync_id = ?',
        whereArgs: [syncId],
        limit: 1,
      );

      if (existantes.isNotEmpty &&
          existantes.first['statut_sync'] == 'a_synchroniser') {
        continue;
      }

      final conducteurId = await _trouverIdLocalParSyncId(
        db,
        'conducteurs',
        data['conducteur_sync_id'] as String?,
      );
      final vehiculeId = await _trouverIdLocalParSyncId(
        db,
        'vehicules',
        data['vehicule_sync_id'] as String?,
      );
      if (conducteurId == null || vehiculeId == null) continue;

      final valeurs = {
        'sync_id': syncId,
        'conducteur_id': conducteurId,
        'vehicule_id': vehiculeId,
        'date_debut': data['date_debut'] ?? DateTime.now().toIso8601String(),
        'date_fin': data['date_fin'],
        'statut_sync': 'synchronise',
      };

      if (existantes.isEmpty) {
        await db.insert('affectations', valeurs);
      } else {
        await db.update(
          'affectations',
          valeurs,
          where: 'sync_id = ?',
          whereArgs: [syncId],
        );
      }
      compteur++;
    }
    return compteur;
  }

  Future<int> _recupererBons() async {
    final db = await DatabaseHelper.instance.database;
    final snapshot = await FirebaseService.instance
        .collection('bons_carburant')
        .get();
    int compteur = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final syncId = (data['sync_id'] as String?) ?? doc.id;
      final existants = await db.query(
        'bons_carburant',
        where: 'sync_id = ?',
        whereArgs: [syncId],
        limit: 1,
      );

      if (existants.isNotEmpty &&
          existants.first['statut_sync'] == 'a_synchroniser') {
        continue;
      }

      final stationId = await _trouverIdLocalParSyncId(
        db,
        'stations',
        data['station_sync_id'] as String?,
      );
      final conducteurId = await _trouverIdLocalParSyncId(
        db,
        'conducteurs',
        data['conducteur_sync_id'] as String?,
      );
      final vehiculeId = await _trouverIdLocalParSyncId(
        db,
        'vehicules',
        data['vehicule_sync_id'] as String?,
      );
      if (stationId == null || conducteurId == null || vehiculeId == null) {
        continue;
      }

      final valeurs = {
        'sync_id': syncId,
        'numero_bon': data['numero_bon'],
        'station_id': stationId,
        'conducteur_id': conducteurId,
        'vehicule_id': vehiculeId,
        'date_heure': data['date_heure'] ?? DateTime.now().toIso8601String(),
        'kilometrage': ((data['kilometrage'] as num?) ?? 0).toDouble(),
        'type_carburant': data['type_carburant'] ?? 'Gasoil',
        'litres': ((data['litres'] as num?) ?? 0).toDouble(),
        'prix_unitaire': ((data['prix_unitaire'] as num?) ?? 0).toDouble(),
        'montant_total': ((data['montant_total'] as num?) ?? 0).toDouble(),
        'statut': data['statut'] ?? 'cree',
        'chemin_image': existants.isNotEmpty
            ? existants.first['chemin_image']
            : null,
        'image_url': data['image_url'],
        'statut_sync': 'synchronise',
      };

      if (existants.isEmpty) {
        await db.insert('bons_carburant', valeurs);
      } else {
        await db.update(
          'bons_carburant',
          valeurs,
          where: 'sync_id = ?',
          whereArgs: [syncId],
        );
      }
      compteur++;
    }
    return compteur;
  }
}
