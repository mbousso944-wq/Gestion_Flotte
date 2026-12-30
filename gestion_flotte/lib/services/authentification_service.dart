import 'package:firebase_auth/firebase_auth.dart';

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
