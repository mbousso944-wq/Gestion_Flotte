import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Résultat structuré de l'extraction OCR d'un ticket de carburant.
class ResultatOcrBon {
  final String cheminImage;
  final String texteBrut;
  final String? stationTexte;
  final DateTime? dateHeure;
  final String? numeroBon;
  final String? vehiculeTexte;
  final String? plaque;
  final String? conducteurTexte;
  final double? kilometrage;
  final String? typeCarburant;
  final double? litres;
  final double? prixUnitaire;
  final double? montantTotal;

  const ResultatOcrBon({
    required this.cheminImage,
    required this.texteBrut,
    this.stationTexte,
    this.dateHeure,
    this.numeroBon,
    this.vehiculeTexte,
    this.plaque,
    this.conducteurTexte,
    this.kilometrage,
    this.typeCarburant,
    this.litres,
    this.prixUnitaire,
    this.montantTotal,
  });

  /// Nombre de champs reconnus automatiquement (utile pour informer l'utilisateur).
  int get nombreChampsDetectes {
    final champs = [
      stationTexte,
      dateHeure,
      numeroBon,
      vehiculeTexte,
      plaque,
      conducteurTexte,
      kilometrage,
      typeCarburant,
      litres,
      prixUnitaire,
      montantTotal,
    ];
    return champs.where((c) => c != null).length;
  }
}

/// Service de capture d'image (caméra / galerie) et d'extraction OCR ML Kit.
class OcrService {
  static final OcrService instance = OcrService._();

  OcrService._();

  final ImagePicker _picker = ImagePicker();

  /// Ouvre la caméra ou la galerie, puis copie l'image dans un dossier permanent.
  Future<String?> choisirEtSauvegarderImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1800,
    );

    if (image == null) return null;

    final dossierApp = await getApplicationDocumentsDirectory();
    final dossierTickets = Directory(p.join(dossierApp.path, 'tickets'));
    if (!dossierTickets.existsSync()) {
      await dossierTickets.create(recursive: true);
    }

    final extension = p.extension(image.path).isEmpty
        ? '.jpg'
        : p.extension(image.path);
    final cheminDestination = p.join(
      dossierTickets.path,
      'ticket_${const Uuid().v4()}$extension',
    );

    await File(image.path).copy(cheminDestination);
    return cheminDestination;
  }

  /// Exécute ML Kit Text Recognition sur l'image et extrait les champs du ticket.
  Future<ResultatOcrBon> analyserTicket(String cheminImage) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final inputImage = InputImage.fromFilePath(cheminImage);
      final recognizedText = await recognizer.processImage(inputImage);

      return extraireChampsDepuisTexte(
        cheminImage: cheminImage,
        texteBrut: recognizedText.text,
      );
    } finally {
      await recognizer.close();
    }
  }

  /// Normalise une chaîne (minuscules, sans accents courants) pour faciliter la comparaison.
  static String normaliser(String texte) {
    return texte
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parseur pur (testable sans caméra) adapté aux tickets du sujet et tickets proches.
  static ResultatOcrBon extraireChampsDepuisTexte({
    required String cheminImage,
    required String texteBrut,
  }) {
    final lignes = texteBrut
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final texteNormalise = normaliser(texteBrut);

    // 1. Station-service (souvent en première ligne ou contenant "STATION")
    String? stationTexte;
    for (final ligne in lignes) {
      if (normaliser(ligne).contains('station')) {
        stationTexte = ligne;
        break;
      }
    }

    // 2. Date et heure (ex: 14/12/2026 08:42 ou 14/12/2026)
    DateTime? dateHeure;
    final matchDate = RegExp(
      r'(\d{2})[/\-](\d{2})[/\-](\d{4})(?:\s+(\d{2})[:hH](\d{2}))?',
    ).firstMatch(texteBrut);
    if (matchDate != null) {
      final jour = int.tryParse(matchDate.group(1)!);
      final mois = int.tryParse(matchDate.group(2)!);
      final annee = int.tryParse(matchDate.group(3)!);
      final heure = int.tryParse(matchDate.group(4) ?? '') ?? 0;
      final minute = int.tryParse(matchDate.group(5) ?? '') ?? 0;
      if (jour != null &&
          mois != null &&
          annee != null &&
          mois >= 1 &&
          mois <= 12 &&
          jour >= 1 &&
          heure >= 0 &&
          heure <= 23 &&
          minute >= 0 &&
          minute <= 59) {
        final candidate = DateTime(annee, mois, jour, heure, minute);
        if (candidate.year == annee &&
            candidate.month == mois &&
            candidate.day == jour) {
          dateHeure = candidate;
        }
      }
    }

    // 3. Numéro de bon (ex: BC-2026-0142)
    String? numeroBon;
    final matchBon = RegExp(
      r'\b(BC[\-\s]?\d{4}[\-\s]?\d{3,6})\b',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchBon != null) {
      numeroBon = matchBon.group(1)!.replaceAll(' ', '-').toUpperCase();
    } else {
      final valeurBon = _extraireApresLabel(lignes, [
        'bon carb',
        'n° bon',
        'no bon',
      ]);
      if (valeurBon != null && valeurBon.isNotEmpty) {
        numeroBon = valeurBon.toUpperCase();
      }
    }

    // 4. Plaque d'immatriculation (ex: DK-4521-AB)
    String? plaque;
    final matchPlaque = RegExp(
      r'\b([A-Z]{2}[\-\s]?\d{3,5}[\-\s]?[A-Z]{2})\b',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchPlaque != null) {
      plaque = matchPlaque.group(1)!.replaceAll(' ', '-').toUpperCase();
    } else {
      plaque = _extraireApresLabel(lignes, [
        'plaque',
        'immatriculation',
      ])?.toUpperCase();
    }

    // 5. Véhicule (ex: Camion Actros)
    final vehiculeTexte = _extraireApresLabel(lignes, ['vehicule']);

    // 6. Conducteur (ex: Ibrahima SOW)
    final conducteurTexte = _extraireApresLabel(lignes, [
      'conducteur',
      'chauffeur',
    ]);

    // 7. Kilométrage (ex: 184 320 km)
    double? kilometrage;
    final matchKm = RegExp(
      r'kilom[eéè]trage\s*[:\-]?\s*([\d\s.,]+)\s*km?',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchKm != null) {
      kilometrage = _parserNombre(matchKm.group(1)!, estEntier: true);
    } else {
      final matchKmSimple = RegExp(
        r'(\d{1,3}(?:[\s.]\d{3})+|\d{4,7})\s*km\b',
        caseSensitive: false,
      ).firstMatch(texteBrut);
      if (matchKmSimple != null) {
        kilometrage = _parserNombre(matchKmSimple.group(1)!, estEntier: true);
      }
    }

    // 8. Type de carburant
    String? typeCarburant;
    if (texteNormalise.contains('super sans plomb') ||
        texteNormalise.contains('sans plomb') ||
        RegExp(r'\bsuper\b').hasMatch(texteNormalise)) {
      typeCarburant = 'Super sans plomb';
    } else if (texteNormalise.contains('gasoil') ||
        texteNormalise.contains('gazole') ||
        texteNormalise.contains('diesel')) {
      typeCarburant = 'Gasoil';
    } else if (texteNormalise.contains('essence')) {
      typeCarburant = 'Super sans plomb';
    }

    // 9. Litres (ex: Quantite : 85.00 L)
    double? litres;
    final matchLitres = RegExp(
      r'quantit[eéè]?\s*[:\-]?\s*([\d\s.,]+)\s*l\b',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchLitres != null) {
      litres = _parserNombre(matchLitres.group(1)!);
    } else {
      final matchLitresSimple = RegExp(r'(\d{1,4}[.,]\d{1,2})\s*L\b')
          .firstMatch(texteBrut);
      if (matchLitresSimple != null) {
        litres = _parserNombre(matchLitresSimple.group(1)!);
      }
    }

    // 10. Prix unitaire (ex: Prix unit.: 755 FCFA/L)
    double? prixUnitaire;
    final matchPrix = RegExp(
      r'prix\s*unit\.?\s*[:\-]?\s*([\d\s.,]+)\s*(?:fcfa|f)?',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchPrix != null) {
      prixUnitaire = _parserNombre(matchPrix.group(1)!, estEntier: true);
    } else {
      final matchPrixSimple = RegExp(
        r'([\d\s.,]+)\s*FCFA\s*/\s*L',
        caseSensitive: false,
      ).firstMatch(texteBrut);
      if (matchPrixSimple != null) {
        prixUnitaire = _parserNombre(
          matchPrixSimple.group(1)!,
          estEntier: true,
        );
      }
    }

    // 11. Montant total (ex: TOTAL : 64 175 FCFA)
    double? montantTotal;
    final matchTotal = RegExp(
      r'total\s*[:\-]?\s*([\d\s.,]+)\s*(?:fcfa|f)?',
      caseSensitive: false,
    ).firstMatch(texteBrut);
    if (matchTotal != null) {
      montantTotal = _parserNombre(matchTotal.group(1)!, estEntier: true);
    }

    return ResultatOcrBon(
      cheminImage: cheminImage,
      texteBrut: texteBrut,
      stationTexte: stationTexte,
      dateHeure: dateHeure,
      numeroBon: numeroBon,
      vehiculeTexte: vehiculeTexte,
      plaque: plaque,
      conducteurTexte: conducteurTexte,
      kilometrage: kilometrage,
      typeCarburant: typeCarburant,
      litres: litres,
      prixUnitaire: prixUnitaire,
      montantTotal: montantTotal,
    );
  }

  static String? _extraireApresLabel(List<String> lignes, List<String> labels) {
    for (int i = 0; i < lignes.length; i++) {
      final ligneNorm = normaliser(lignes[i]);
      for (final label in labels) {
        if (ligneNorm.startsWith(label)) {
          final indexDeuxPoints = lignes[i].indexOf(':');
          if (indexDeuxPoints != -1 && indexDeuxPoints + 1 < lignes[i].length) {
            final valeur = lignes[i].substring(indexDeuxPoints + 1).trim();
            if (valeur.isNotEmpty) return valeur;
          }
          // Si ML Kit a séparé l'étiquette et la valeur sur deux lignes
          if (i + 1 < lignes.length) {
            final suivante = lignes[i + 1].trim();
            if (suivante.isNotEmpty && !suivante.endsWith(':')) {
              return suivante;
            }
          }
        }
      }
    }
    return null;
  }

  static double? _parserNombre(String brut, {bool estEntier = false}) {
    final nettoye = brut.trim().replaceAll(RegExp(r'[\s\u00A0]'), '');
    if (nettoye.isEmpty) return null;

    if (estEntier) {
      // Pour les montants/km/prix en FCFA, retirer les séparateurs de milliers éventuels
      final sansSeparateurs = nettoye.replaceAll(
        RegExp(r'[.,](?=\d{3}\b)'),
        '',
      );
      return double.tryParse(sansSeparateurs.replaceAll(',', '.'));
    }

    return double.tryParse(nettoye.replaceAll(',', '.'));
  }
}
