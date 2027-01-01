import 'package:firebase_auth/firebase_auth.dart';

import '../database/database_helper.dart';

import 'firebase_service.dart';

class AuthentificationService {
  static final AuthentificationService instance = AuthentificationService._();

  AuthentificationService._();

  final FirebaseAuth _auth = FirebaseService.instance.auth;

  // Récupérer l'utilisateur connecté
  User? get utilisateurConnecte => _auth.currentUser;

  // Inscrire un utilisateur
  Future<UserCredential> inscrire({
    required String email,
    required String motDePasse,
  }) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: motDePasse,
    );
  }

  // Récupérer le rôle de l'utilisateur connecté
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

    final document = await FirebaseService.instance
        .collection('users')
        .doc(firebaseUid)
        .get();

    final profil = document.data();

    if (profil == null) {
      throw StateError('Profil utilisateur introuvable.');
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

    if (role == 'conducteur' && conducteurSyncId is! String) {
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
        await transaction.insert('conducteurs', {
          'sync_id': conducteurSyncId,
          'user_id': userId,
          'nom': nom,
          'prenom': prenom,
          'telephone': telephone,
          'email': email,
          'statut_sync': 'synchronise',
        });
      }
    });

    return role;
  }

  // Vérifier que le profil du conducteur existe dans SQLite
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
      throw StateError('Identifiant conducteur introuvable.');
    }

    final conducteurExistant = await db.query(
      'conducteurs',
      columns: ['id'],
      where: 'sync_id = ?',
      whereArgs: [conducteurSyncId],
      limit: 1,
    );

    await db.transaction((transaction) async {
      if (conducteurExistant.isNotEmpty) {
        await transaction.update(
          'conducteurs',
          {'user_id': userId},
          where: 'sync_id = ?',
          whereArgs: [conducteurSyncId],
        );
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
    });
  }

  // Connecter un utilisateur
  Future<UserCredential> connecter({
    required String email,
    required String motDePasse,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email,
      password: motDePasse,
    );
  }

  // Déconnecter l'utilisateur
  Future<void> deconnecter() async {
    await _auth.signOut();
  }
}
