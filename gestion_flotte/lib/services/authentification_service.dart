import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import 'firebase_service.dart';

class AuthentificationService {
  static final AuthentificationService instance = AuthentificationService._();
  static bool _inscriptionEnCours = false;

  AuthentificationService._();

  final FirebaseAuth _auth = FirebaseService.instance.auth;

  static bool get inscriptionEnCours => _inscriptionEnCours;

  User? get utilisateurConnecte => _auth.currentUser;

  Future<void> envoyerLienReinitialisation(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserCredential> inscrire({
    required String nom,
    required String prenom,
    required String telephone,
    required String email,
    required String motDePasse,
  }) async {
    _inscriptionEnCours = true;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: motDePasse,
      );
      final utilisateur = credential.user;
      if (utilisateur == null) {
        throw StateError('Firebase n’a pas retourné le compte créé.');
      }

      try {
        final nomComplet = '$prenom $nom'.trim();
        await utilisateur.updateDisplayName(nomComplet);

        final userSyncId = const Uuid().v4();
        final conducteurSyncId = const Uuid().v4();
        final emailNormalise = email.trim().toLowerCase();
        final profil = {
          'sync_id': userSyncId,
          'firebase_uid': utilisateur.uid,
          'nom': nom.trim(),
          'prenom': prenom.trim(),
          'telephone': telephone.trim(),
          'email': emailNormalise,
          'role': 'conducteur',
          'conducteur_sync_id': conducteurSyncId,
        };

        await FirebaseService.instance
            .collection('users')
            .doc(utilisateur.uid)
            .set(profil);

        final db = await DatabaseHelper.instance.database;
        await db.transaction((transaction) async {
          final userId = await transaction.insert('users', {
            'sync_id': userSyncId,
            'firebase_uid': utilisateur.uid,
            'nom': nom.trim(),
            'prenom': prenom.trim(),
            'telephone': telephone.trim(),
            'email': emailNormalise,
            'role': 'conducteur',
          });

          await transaction.insert('conducteurs', {
            'sync_id': conducteurSyncId,
            'user_id': userId,
            'nom': nom.trim(),
            'prenom': prenom.trim(),
            'telephone': telephone.trim(),
            'email': emailNormalise,
            'statut_sync': 'a_synchroniser',
          });
        });
      } finally {
        await _auth.signOut();
      }

      return credential;
    } finally {
      _inscriptionEnCours = false;
    }
  }

  Future<String> obtenirRole(String firebaseUid) async {
    final db = await DatabaseHelper.instance.database;
    final locaux = await db.query(
      'users',
      where: 'firebase_uid = ?',
      whereArgs: [firebaseUid],
      limit: 1,
    );

    if (locaux.isNotEmpty) {
      final role = locaux.first['role'] as String;
      if (role == 'conducteur') {
        await _assurerConducteurLocal(locaux.first);
      }
      return role;
    }

    if (_inscriptionEnCours) return 'inscription_en_cours';

    final document = await FirebaseService.instance
        .collection('users')
        .doc(firebaseUid)
        .get();
    final profil = document.data();
    if (profil == null) {
      throw StateError(
        'Profil introuvable. Un gestionnaire doit configurer votre rôle.',
      );
    }

    final role = profil['role'];
    if (role != 'conducteur' && role != 'gestionnaire') {
      throw StateError('Le rôle associé au compte n’est pas reconnu.');
    }

    final syncId = profil['sync_id'];
    final nom = profil['nom'];
    final prenom = profil['prenom'];
    final email = profil['email'];
    if (syncId is! String ||
        nom is! String ||
        prenom is! String ||
        email is! String) {
      throw StateError('Le profil distant est incomplet.');
    }

    final telephone = profil['telephone'] as String? ?? '';
    final conducteurSyncId = profil['conducteur_sync_id'];
    if (role == 'conducteur' &&
        (conducteurSyncId is! String || conducteurSyncId.trim().isEmpty)) {
      throw StateError('Le profil conducteur distant est incomplet.');
    }

    await db.transaction((transaction) async {
      final userId = await transaction.insert('users', {
        'sync_id': syncId,
        'firebase_uid': firebaseUid,
        'nom': nom,
        'prenom': prenom,
        'telephone': telephone,
        'email': email,
        'role': role,
      });

      if (role == 'conducteur') {
        await _lierOuCreerConducteur(
          transaction,
          conducteurSyncId as String,
          userId,
          {
            'nom': nom,
            'prenom': prenom,
            'telephone': telephone,
            'email': email,
          },
        );
      }
    });

    return role;
  }

  Future<void> _assurerConducteurLocal(Map<String, Object?> utilisateur) async {
    final db = await DatabaseHelper.instance.database;
    final userId = utilisateur['id'] as int;
    final conducteursLies = await db.query(
      'conducteurs',
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (conducteursLies.isNotEmpty) return;

    final firebaseUid = utilisateur['firebase_uid'] as String;
    final document = await FirebaseService.instance
        .collection('users')
        .doc(firebaseUid)
        .get();
    final profil = document.data();
    final conducteurSyncId = profil?['conducteur_sync_id'];
    if (conducteurSyncId is! String || conducteurSyncId.trim().isEmpty) {
      throw StateError(
        'Le profil distant ne contient pas d’identifiant conducteur valide.',
      );
    }

    await db.transaction((transaction) async {
      await _lierOuCreerConducteur(
        transaction,
        conducteurSyncId,
        userId,
        utilisateur,
      );
    });
  }

  Future<void> _lierOuCreerConducteur(
    Transaction transaction,
    String conducteurSyncId,
    int userId,
    Map<String, Object?> utilisateur,
  ) async {
    final conducteurs = await transaction.query(
      'conducteurs',
      where: 'sync_id = ?',
      whereArgs: [conducteurSyncId],
      limit: 1,
    );

    if (conducteurs.isNotEmpty) {
      final userIdExistant = conducteurs.first['user_id'] as int?;
      if (userIdExistant != null && userIdExistant != userId) {
        throw StateError(
          'Cette fiche conducteur est déjà associée à un autre compte.',
        );
      }

      if (userIdExistant == null) {
        await transaction.update(
          'conducteurs',
          {'user_id': userId},
          where: 'sync_id = ?',
          whereArgs: [conducteurSyncId],
        );
      }
      return;
    }

    await transaction.insert('conducteurs', {
      'sync_id': conducteurSyncId,
      'user_id': userId,
      'nom': utilisateur['nom'],
      'prenom': utilisateur['prenom'],
      'telephone': utilisateur['telephone'] ?? '',
      'email': utilisateur['email'],
      'statut_sync': 'synchronise',
    });
  }

  Future<UserCredential> connecter({
    required String email,
    required String motDePasse,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: motDePasse,
    );
  }

  Future<void> deconnecter() async {
    await _auth.signOut();
  }
}
