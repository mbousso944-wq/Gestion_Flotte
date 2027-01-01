import 'package:flutter_test/flutter_test.dart';

import 'package:gestion_flotte/services/ocr_service.dart';

class _TicketAttendu {
  final String nom;
  final String texte;
  final String station;
  final DateTime dateHeure;
  final String numeroBon;
  final String vehicule;
  final String plaque;
  final String conducteur;
  final double kilometrage;
  final String carburant;
  final double litres;
  final double prixUnitaire;
  final double montant;

  const _TicketAttendu({
    required this.nom,
    required this.texte,
    required this.station,
    required this.dateHeure,
    required this.numeroBon,
    required this.vehicule,
    required this.plaque,
    required this.conducteur,
    required this.kilometrage,
    required this.carburant,
    required this.litres,
    required this.prixUnitaire,
    required this.montant,
  });
}

void main() {
  final tickets = [
    _TicketAttendu(
      nom: 'Ticket Oasis',
      texte: '''
STATION OASIS THIES
Route de Dakar, Thies
Tel: 33 951 00 00
TICKET DE CAISSE N° 004821
14/12/2026 08:42
Bon carb.: BC-2026-0142
Vehicule : Camion Actros
Plaque : DK-4521-AB
Conducteur: Ibrahima SOW
Kilometrage: 184 320 km
Pompe: N 3
Produit : GASOIL
Quantite : 85.00 L
Prix unit.: 755 FCFA/L
TOTAL : 64 175 FCFA
''',
      station: 'STATION OASIS THIES',
      dateHeure: DateTime(2026, 12, 14, 8, 42),
      numeroBon: 'BC-2026-0142',
      vehicule: 'Camion Actros',
      plaque: 'DK-4521-AB',
      conducteur: 'Ibrahima SOW',
      kilometrage: 184320,
      carburant: 'Gasoil',
      litres: 85,
      prixUnitaire: 755,
      montant: 64175,
    ),
    _TicketAttendu(
      nom: 'Ticket Horizon',
      texte: '''
STATION HORIZON MBOUR
Avenue Caroline Faye, Mbour
TICKET DE CAISSE N° 017394
15/12/2026 14:15
Bon carb.: BC-2026-0157
Vehicule : Camion Renault
Plaque : DK-7712-EF
Conducteur: Moussa FALL
Kilometrage: 251 604 km
Produit : GASOIL
Quantite : 120.00 L
Prix unit.: 755 FCFA/L
TOTAL : 90 600 FCFA
''',
      station: 'STATION HORIZON MBOUR',
      dateHeure: DateTime(2026, 12, 15, 14, 15),
      numeroBon: 'BC-2026-0157',
      vehicule: 'Camion Renault',
      plaque: 'DK-7712-EF',
      conducteur: 'Moussa FALL',
      kilometrage: 251604,
      carburant: 'Gasoil',
      litres: 120,
      prixUnitaire: 755,
      montant: 90600,
    ),
    _TicketAttendu(
      nom: 'Ticket Teranga',
      texte: '''
STATION TERANGA RUFISQUE
Route de Bargny, Rufisque
TICKET DE CAISSE N° 009267
16/12/2026 17:30
Bon carb.: BC-2026-0163
Vehicule : Toyota Hilux
Plaque : DK-8830-CD
Conducteur: Awa DIALLO
Kilometrage: 96 750 km
Produit : SUPER SANS PLOMB
Quantite : 42.30 L
Prix unit.: 990 FCFA/L
TOTAL : 41 877 FCFA
''',
      station: 'STATION TERANGA RUFISQUE',
      dateHeure: DateTime(2026, 12, 16, 17, 30),
      numeroBon: 'BC-2026-0163',
      vehicule: 'Toyota Hilux',
      plaque: 'DK-8830-CD',
      conducteur: 'Awa DIALLO',
      kilometrage: 96750,
      carburant: 'Super sans plomb',
      litres: 42.3,
      prixUnitaire: 990,
      montant: 41877,
    ),
  ];

  for (final ticket in tickets) {
    test('${ticket.nom} : extrait tous les champs attendus', () {
      final resultat = OcrService.extraireChampsDepuisTexte(
        cheminImage: 'ticket.png',
        texteBrut: ticket.texte,
      );

      expect(resultat.stationTexte, ticket.station);
      expect(resultat.dateHeure, ticket.dateHeure);
      expect(resultat.numeroBon, ticket.numeroBon);
      expect(resultat.vehiculeTexte, ticket.vehicule);
      expect(resultat.plaque, ticket.plaque);
      expect(resultat.conducteurTexte, ticket.conducteur);
      expect(resultat.kilometrage, ticket.kilometrage);
      expect(resultat.typeCarburant, ticket.carburant);
      expect(resultat.litres, ticket.litres);
      expect(resultat.prixUnitaire, ticket.prixUnitaire);
      expect(resultat.montantTotal, ticket.montant);
      expect(resultat.nombreChampsDetectes, 11);
    });
  }

  test('accepte les séparateurs et libellés souvent altérés par OCR', () {
    final resultat = OcrService.extraireChampsDepuisTexte(
      cheminImage: 'ticket-bruite.png',
      texteBrut: '''
STATION OASIS THIES
14-12-2026 08h42
Bon carb.: BC 2026 0142
Vehicule :
Camion Actros
Plaque : DK 4521 AB
Conducteur :
Ibrahima SOW
Kilometrage: 184.320 km
Produit : GAZOLE
Quantite : 85,00 L
Prix unit.: 755 FCFA/L
TOTAL : 64,175 FCFA
''',
    );

    expect(resultat.dateHeure, DateTime(2026, 12, 14, 8, 42));
    expect(resultat.numeroBon, 'BC-2026-0142');
    expect(resultat.vehiculeTexte, 'Camion Actros');
    expect(resultat.plaque, 'DK-4521-AB');
    expect(resultat.conducteurTexte, 'Ibrahima SOW');
    expect(resultat.kilometrage, 184320);
    expect(resultat.typeCarburant, 'Gasoil');
    expect(resultat.litres, 85);
    expect(resultat.prixUnitaire, 755);
    expect(resultat.montantTotal, 64175);
  });

  test('rejette les dates et heures impossibles', () {
    final dateImpossible = OcrService.extraireChampsDepuisTexte(
      cheminImage: 'date-invalide.png',
      texteBrut: '31/02/2026 10:15',
    );
    final heureImpossible = OcrService.extraireChampsDepuisTexte(
      cheminImage: 'heure-invalide.png',
      texteBrut: '14/12/2026 25:70',
    );

    expect(dateImpossible.dateHeure, isNull);
    expect(heureImpossible.dateHeure, isNull);
  });

  test('un texte illisible ne fabrique pas de valeurs', () {
    final resultat = OcrService.extraireChampsDepuisTexte(
      cheminImage: 'illisible.png',
      texteBrut: 'Reçu sans information exploitable',
    );

    expect(resultat.nombreChampsDetectes, 0);
    expect(resultat.numeroBon, isNull);
    expect(resultat.litres, isNull);
    expect(resultat.montantTotal, isNull);
  });
}
