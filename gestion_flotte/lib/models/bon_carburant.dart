class BonCarburant {
  final int? id;
  final String syncId;
  final String? numeroBon;
  final int stationId;
  final int conducteurId;
  final int vehiculeId;
  final String dateHeure;
  final double kilometrage;
  final String typeCarburant;
  final double litres;
  final double prixUnitaire;
  final double montantTotal;
  final String statut;
  final String? cheminImage;
  final String? imageUrl;
  final String statutSync;

  // Constructeur
  BonCarburant({
    this.id,
    required this.syncId,
    this.numeroBon,
    required this.stationId,
    required this.conducteurId,
    required this.vehiculeId,
    required this.dateHeure,
    required this.kilometrage,
    required this.typeCarburant,
    required this.litres,
    required this.prixUnitaire,
    required this.montantTotal,
    this.statut = 'cree',
    this.cheminImage,
    this.imageUrl,
    this.statutSync = 'a_synchroniser',
  });

  // Convertir une ligne SQLite en objet BonCarburant
  factory BonCarburant.fromMap(Map<String, dynamic> map) {
    return BonCarburant(
      id: map['id'] as int?,
      syncId: map['sync_id'] as String,
      numeroBon: map['numero_bon'] as String?,
      stationId: map['station_id'] as int,
      conducteurId: map['conducteur_id'] as int,
      vehiculeId: map['vehicule_id'] as int,
      dateHeure: map['date_heure'] as String,
      kilometrage: (map['kilometrage'] as num).toDouble(),
      typeCarburant: map['type_carburant'] as String,
      litres: (map['litres'] as num).toDouble(),
      prixUnitaire: (map['prix_unitaire'] as num).toDouble(),
      montantTotal: (map['montant_total'] as num).toDouble(),
      statut: map['statut'] as String,
      cheminImage: map['chemin_image'] as String?,
      imageUrl: map['image_url'] as String?,
      statutSync: map['statut_sync'] as String,
    );
  }

  // Convertir un objet BonCarburant en Map pour SQLite
  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'sync_id': syncId,
      'numero_bon': numeroBon,
      'station_id': stationId,
      'conducteur_id': conducteurId,
      'vehicule_id': vehiculeId,
      'date_heure': dateHeure,
      'kilometrage': kilometrage,
      'type_carburant': typeCarburant,
      'litres': litres,
      'prix_unitaire': prixUnitaire,
      'montant_total': montantTotal,
      'statut': statut,
      'chemin_image': cheminImage,
      'image_url': imageUrl,
      'statut_sync': statutSync,
    };

    if (id != null) {
      map['id'] = id;
    }

    return map;
  }
}
