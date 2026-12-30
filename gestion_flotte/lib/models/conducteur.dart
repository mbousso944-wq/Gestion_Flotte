class Conducteur {
  final int? id;
  final String syncId;
  final int? userId;
  final String nom;
  final String prenom;
  final String telephone;
  final String? email;
  final String? numeroPermis;
  final String statutSync;

  // Constructeur
  Conducteur({
    this.id,
    required this.syncId,
    this.userId,
    required this.nom,
    required this.prenom,
    required this.telephone,
    this.email,
    this.numeroPermis,
    this.statutSync = 'a_synchroniser',
  });

  // Convertir une ligne SQLite en objet Conducteur
  factory Conducteur.fromMap(Map<String, dynamic> map) {
    return Conducteur(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      userId: map['user_id'] as int?,
      nom: map['nom'] as String,
      prenom: map['prenom'] as String,
      telephone: map['telephone'] as String,
      email: map['email'] as String?,
      numeroPermis: map['numero_permis'] as String?,
      statutSync: map['statut_sync'] as String,
    );
  }

  // Convertir un objet Conducteur en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'user_id': userId,
      'nom': nom,
      'prenom': prenom,
      'telephone': telephone,
      'email': email,
      'numero_permis': numeroPermis,
      'statut_sync': statutSync,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
