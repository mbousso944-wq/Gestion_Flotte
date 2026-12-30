class Vehicule {
  final int? id;
  final String syncId;
  final String immatriculation;
  final String marque;
  final String modele;
  final String type;
  final String carburant;
  final double capaciteReservoir;
  final double kilometrage;
  final String etat;
  final String statutSync;

  // Constructeur
  Vehicule({
    this.id,
    required this.syncId,
    required this.immatriculation,
    required this.marque,
    required this.modele,
    required this.type,
    required this.carburant,
    required this.capaciteReservoir,
    required this.kilometrage,
    required this.etat,
    this.statutSync = 'a_synchroniser',
  });

  // Convertir une ligne SQLite en objet Vehicule
  factory Vehicule.fromMap(Map<String, dynamic> map) {
    return Vehicule(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      immatriculation: map['immatriculation'] as String,
      marque: map['marque'] as String,
      modele: map['modele'] as String,
      type: map['type'] as String,
      carburant: map['carburant'] as String,
      capaciteReservoir: (map['capacite_reservoir'] as num).toDouble(),
      kilometrage: (map['kilometrage'] as num).toDouble(),
      etat: map['etat'] as String,
      statutSync: map['statut_sync'] as String,
    );
  }

  // Convertir un objet Vehicule en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'immatriculation': immatriculation,
      'marque': marque,
      'modele': modele,
      'type': type,
      'carburant': carburant,
      'capacite_reservoir': capaciteReservoir,
      'kilometrage': kilometrage,
      'etat': etat,
      'statut_sync': statutSync,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
