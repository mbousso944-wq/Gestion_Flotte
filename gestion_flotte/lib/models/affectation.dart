class Affectation {
  final int? id;
  final String syncId;
  final int conducteurId;
  final int vehiculeId;
  final String dateDebut;
  final String? dateFin;
  final String statutSync;

  // Constructeur
  Affectation({
    this.id,
    required this.syncId,
    required this.conducteurId,
    required this.vehiculeId,
    required this.dateDebut,
    this.dateFin,
    this.statutSync = 'a_synchroniser',
  });

  // Convertir une ligne SQLite en objet Affectation
  factory Affectation.fromMap(Map<String, dynamic> map) {
    return Affectation(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      conducteurId: map['conducteur_id'] as int,
      vehiculeId: map['vehicule_id'] as int,
      dateDebut: map['date_debut'] as String,
      dateFin: map['date_fin'] as String?,
      statutSync: map['statut_sync'] as String,
    );
  }

  // Convertir un objet Affectation en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'conducteur_id': conducteurId,
      'vehicule_id': vehiculeId,
      'date_debut': dateDebut,
      'date_fin': dateFin,
      'statut_sync': statutSync,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
