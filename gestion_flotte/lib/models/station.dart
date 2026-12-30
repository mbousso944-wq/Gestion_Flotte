class Station {
  final int? id;
  final String syncId;
  final String nom;
  final String? adresse;
  final String? localisation;
  final String? contact;
  final bool active;
  final String statutSync;

  // Constructeur
  Station({
    this.id,
    required this.syncId,
    required this.nom,
    this.adresse,
    this.localisation,
    this.contact,
    this.active = true,
    this.statutSync = 'a_synchroniser',
  });

  // Convertir une ligne SQLite en objet Station
  factory Station.fromMap(Map<String, dynamic> map) {
    return Station(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      nom: map['nom'] as String,
      adresse: map['adresse'] as String?,
      localisation: map['localisation'] as String?,
      contact: map['contact'] as String?,
      active: map['active'] == 1,
      statutSync: map['statut_sync'] as String,
    );
  }

  // Convertir un objet Station en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'nom': nom,
      'adresse': adresse,
      'localisation': localisation,
      'contact': contact,
      'active': active ? 1 : 0,
      'statut_sync': statutSync,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
