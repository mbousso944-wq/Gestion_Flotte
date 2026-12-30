import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  // Instance unique du service
  static final FirebaseService instance = FirebaseService._();

  FirebaseService._();

  // Instance Firebase Authentication
  final FirebaseAuth auth = FirebaseAuth.instance;

  // Instance Cloud Firestore
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Accéder à une collection
  CollectionReference<Map<String, dynamic>> collection(String nomCollection) {
    return firestore.collection(nomCollection);
  }

  // Récupérer l'utilisateur connecté
  User? get utilisateurConnecte => auth.currentUser;
}
