class Utilisateur {
  final int? id;
  final String syncId;
  final String? firebaseUid;
  final String nom;
  final String prenom;
  final String? adresse;
  final String? telephone;
  final String email;
  final String role;

  // Constructeur
  Utilisateur({
    this.id,
    required this.syncId,
    this.firebaseUid,
    required this.nom,
    required this.prenom,
    this.adresse,
    this.telephone,
    required this.email,
    required this.role,
  });

  // Convertir une ligne SQLite en objet Utilisateur
  factory Utilisateur.fromMap(Map<String, dynamic> map) {
    return Utilisateur(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      firebaseUid: map['firebase_uid'] as String?,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      adresse: map['adresse'] as String?,
      telephone: map['telephone'] as String?,
      email: map['email'] as String,
      role: map['role'] as String,
    );
  }

  // Convertir un objet Utilisateur en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'firebase_uid': firebaseUid,
      'nom': nom,
      'prenom': prenom,
      'adresse': adresse,
      'telephone': telephone,
      'email': email,
      'role': role,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
