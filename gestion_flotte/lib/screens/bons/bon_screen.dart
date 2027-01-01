import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../repositories/affectation_repository.dart';
import '../../repositories/bon_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/station_repository.dart';
import '../../repositories/vehicule_repository.dart';
import '../../services/ocr_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_section_header.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/status_badge.dart';
import 'bon_detail_screen.dart';

class BonScreen extends StatefulWidget {
  final int? conducteurId;

  const BonScreen({super.key, this.conducteurId});

  @override
  State<BonScreen> createState() => _BonScreenState();
}

class _BonScreenState extends State<BonScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final BonRepository _bonRepository = BonRepository();
  final AffectationRepository _affectationRepository = AffectationRepository();
  final StationRepository _stationRepository = StationRepository();
  final ConducteurRepository _conducteurRepository = ConducteurRepository();
  final VehiculeRepository _vehiculeRepository = VehiculeRepository();

  final _kilometrageController = TextEditingController();
  final _litresController = TextEditingController();
  final _prixController = TextEditingController();
  final _montantController = TextEditingController();
  final _numeroController = TextEditingController();
  final _rechercheController = TextEditingController();

  List<BonCarburant> _bons = [];
  List<Station> _toutesStations = [];
  List<Station> _stationsActives = [];
  List<Conducteur> _conducteurs = [];
  List<Vehicule> _vehicules = [];

  // État du formulaire (ajout / modification)
  BonCarburant? _bonEnEdition;
  int? _stationId;
  int? _conducteurId;
  int? _vehiculeId;
  DateTime _dateHeure = DateTime.now();
  String _typeCarburant = 'Gasoil';
  bool _montantSaisiManuellement = false;
  String? _cheminImage;
  String? _texteOcrBrut;
  bool _analyseOcrEnCours = false;

  // État des filtres
  int? _filtreStationId;
  int? _filtreConducteurId;
  int? _filtreVehiculeId;
  String? _filtreStatut;
  DateTime? _filtreDateDebut;
  DateTime? _filtreDateFin;
  String _texteRecherche = '';

  bool _chargement = true;
  bool _enregistrement = false;

  static const List<String> _statutsDisponibles = [
    'cree',
    'en_attente_validation',
    'valide',
    'rejete',
  ];

  static const Map<String, String> _libellesStatuts = {
    'cree': 'Créé',
    'en_attente_validation': 'En attente de validation',
    'valide': 'Validé',
    'rejete': 'Rejeté',
  };

  static const List<String> _typesCarburant = [
    'Gasoil',
    'Super sans plomb',
    'Autre',
  ];

  String _libelleStatut(String statut) {
    return _libellesStatuts[statut] ?? statut;
  }

  Color _couleurStatut(String statut) {
    switch (statut) {
      case 'valide':
        return AppColors.success;
      case 'rejete':
        return AppColors.error;
      case 'en_attente_validation':
        return AppColors.warning;
      default:
        return AppColors.secondary;
    }
  }

  String _formaterMontant(double montant) {
    final entier = montant.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < entier.length; i++) {
      final pos = entier.length - i;
      buffer.write(entier[i]);
      if (pos > 1 && pos % 3 == 1) buffer.write(' ');
    }
    return '$buffer FCFA';
  }

  double? _parseNombre(String texte) {
    return double.tryParse(texte.trim().replaceAll(',', '.'));
  }

  double get _montantCalcule {
    final litres = _parseNombre(_litresController.text) ?? 0;
    final prix = _parseNombre(_prixController.text) ?? 0;

    return litres * prix;
  }

  String _formaterDate(DateTime date) {
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(date.day)}/${d(date.month)}/${date.year}';
  }

  String _formaterDateHeure(DateTime date) {
    String d(int n) => n.toString().padLeft(2, '0');
    return '${_formaterDate(date)} ${d(date.hour)}:${d(date.minute)}';
  }

  String _formaterDateHeureIso(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    return _formaterDateHeure(date);
  }

  @override
  void initState() {
    super.initState();
    _conducteurId = widget.conducteurId;
    _filtreConducteurId = widget.conducteurId;
    _chargerDonnees();

    _litresController.addListener(_actualiserMontant);
    _prixController.addListener(_actualiserMontant);
    _rechercheController.addListener(() {
      if (mounted) {
        setState(() => _texteRecherche = _rechercheController.text.trim());
      }
    });
  }

  void _actualiserMontant() {
    if (!mounted) return;
    if (!_montantSaisiManuellement) {
      final total = _montantCalcule;
      final texte = total > 0 ? total.toStringAsFixed(0) : '';
      if (_montantController.text != texte) {
        _montantController.text = texte;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _kilometrageController.dispose();
    _litresController.dispose();
    _prixController.dispose();
    _montantController.dispose();
    _numeroController.dispose();
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> _chargerDonnees() async {
    try {
      final dateDebutIso = _filtreDateDebut != null
          ? DateTime(
              _filtreDateDebut!.year,
              _filtreDateDebut!.month,
              _filtreDateDebut!.day,
            ).toIso8601String()
          : null;
      final dateFinIso = _filtreDateFin != null
          ? DateTime(
              _filtreDateFin!.year,
              _filtreDateFin!.month,
              _filtreDateFin!.day,
              23,
              59,
              59,
            ).toIso8601String()
          : null;

      final resultats = await Future.wait([
        _bonRepository.filtrerBons(
          vehiculeId: _filtreVehiculeId,
          conducteurId: widget.conducteurId ?? _filtreConducteurId,
          stationId: _filtreStationId,
          statut: _filtreStatut,
          dateDebut: dateDebutIso,
          dateFin: dateFinIso,
        ),
        _stationRepository.obtenirStations(inclureInactives: true),
        _conducteurRepository.obtenirConducteurs(),
        _vehiculeRepository.obtenirVehicules(),
      ]);

      if (!mounted) return;

      final toutesStations = resultats[1] as List<Station>;
      var conducteurs = resultats[2] as List<Conducteur>;
      var vehicules = resultats[3] as List<Vehicule>;

      if (widget.conducteurId != null) {
        final conducteur = conducteurs.where(
          (c) => c.id == widget.conducteurId,
        );
        if (conducteur.isEmpty) {
          throw StateError('Le profil conducteur associé est introuvable.');
        }

        final affectations = await _affectationRepository
            .obtenirAffectationsParConducteur(widget.conducteurId!);
        final vehiculesAffectes = affectations
            .where((affectation) => affectation.dateFin == null)
            .map((affectation) => affectation.vehiculeId)
            .toSet();
        vehicules = vehicules
            .where(
              (vehicule) =>
                  vehiculesAffectes.contains(vehicule.id) &&
                  (vehicule.etat == 'Actif' || vehicule.etat == 'Disponible'),
            )
            .toList();
        conducteurs = [conducteur.first];
      }

      if (!mounted) return;

      setState(() {
        _bons = resultats[0] as List<BonCarburant>;
        _toutesStations = toutesStations;
        _stationsActives = toutesStations.where((s) => s.active).toList();
        _conducteurs = conducteurs;
        _vehicules = vehicules;
        if (widget.conducteurId != null) {
          _conducteurId = widget.conducteurId;
          if (_bonEnEdition == null &&
              _vehiculeId == null &&
              _vehicules.length == 1) {
            _vehiculeId = _vehicules.single.id;
          }
        }
        if (_bonEnEdition == null &&
            _stationId != null &&
            !_stationsActives.any((s) => s.id == _stationId)) {
          _stationId = null;
        }
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);

      _afficherMessage('Erreur de chargement : $e', erreur: true);
    }
  }

  void _afficherMessage(String message, {bool erreur = false}) {
    if (erreur) {
      AppSnackBar.erreur(context, message);
    } else {
      AppSnackBar.succes(context, message);
    }
  }

  Future<void> _choisirDateHeure() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateHeure,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (date == null || !mounted) return;

    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateHeure),
    );

    if (!mounted) return;

    setState(() {
      _dateHeure = DateTime(
        date.year,
        date.month,
        date.day,
        heure?.hour ?? _dateHeure.hour,
        heure?.minute ?? _dateHeure.minute,
      );
    });
  }

  void _preparerModification(BonCarburant bon) {
    if (widget.conducteurId != null) return;

    setState(() {
      _bonEnEdition = bon;
      _montantSaisiManuellement = true;
      _cheminImage = bon.cheminImage;
      _texteOcrBrut = null;
      _numeroController.text = bon.numeroBon ?? '';
      _stationId = bon.stationId;
      _conducteurId = bon.conducteurId;
      _vehiculeId = bon.vehiculeId;
      _dateHeure = DateTime.tryParse(bon.dateHeure) ?? DateTime.now();
      _kilometrageController.text = bon.kilometrage.toStringAsFixed(0);
      _typeCarburant = bon.typeCarburant;
      _litresController.text = bon.litres.toStringAsFixed(2);
      _prixController.text = bon.prixUnitaire.toStringAsFixed(0);
      _montantController.text = bon.montantTotal.toStringAsFixed(0);
    });

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _enregistrerBon() async {
    if (widget.conducteurId != null) {
      _conducteurId = widget.conducteurId;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_stationId == null || _conducteurId == null || _vehiculeId == null) {
      _afficherMessage(
        'Sélectionnez une station, un conducteur et un véhicule.',
        erreur: true,
      );
      return;
    }

    final vehicule = _vehicules.firstWhere((v) => v.id == _vehiculeId);
    final litres = _parseNombre(_litresController.text)!;
    final prix = _parseNombre(_prixController.text)!;
    final kilometrage = _parseNombre(_kilometrageController.text)!;
    final montantCalcule = litres * prix;
    final montantSaisi = _parseNombre(_montantController.text);
    final montantFinal = montantSaisi ?? montantCalcule;

    // 1. Contrôle : quantité <= capacité du réservoir
    if (litres > vehicule.capaciteReservoir) {
      _afficherMessage(
        'Quantité invalide : ${litres.toStringAsFixed(2)} L dépasse la capacité '
        'du réservoir (${vehicule.capaciteReservoir.toStringAsFixed(0)} L).',
        erreur: true,
      );
      return;
    }

    // 2. Contrôle : cohérence montant ≈ litres × prix unitaire (tolérance 1 % ou 50 FCFA)
    final ecart = (montantFinal - montantCalcule).abs();
    final tolerance = montantCalcule * 0.01 > 50 ? montantCalcule * 0.01 : 50.0;
    if (ecart > tolerance) {
      _afficherMessage(
        'Montant incohérent : ${montantFinal.toStringAsFixed(0)} FCFA ne correspond '
        'pas à litres × prix (${montantCalcule.toStringAsFixed(0)} FCFA).',
        erreur: true,
      );
      return;
    }

    setState(() => _enregistrement = true);

    try {
      // 3. Contrôle : kilométrage supérieur au précédent (à la création)
      if (_bonEnEdition == null) {
        final dernierKmBon = await _bonRepository
            .obtenirDernierKilometrageVehicule(vehicule.id!);
        final referenceKm =
            dernierKmBon != null && dernierKmBon > vehicule.kilometrage
            ? dernierKmBon
            : vehicule.kilometrage;

        if (kilometrage <= referenceKm) {
          if (!mounted) return;
          _afficherMessage(
            'Le kilométrage doit être supérieur au précédent '
            '(${referenceKm.toStringAsFixed(0)} km).',
            erreur: true,
          );
          return;
        }
      }

      // 4. Anti-doublon (numéro de bon ou mêmes données clés le même jour)
      final numeroNormalise = _numeroController.text.trim().isEmpty
          ? null
          : _numeroController.text.trim().toUpperCase();
      final dateIso = _dateHeure.toIso8601String();

      final doublon = await _bonRepository.existeDoublon(
        numeroBon: numeroNormalise,
        stationId: _stationId!,
        vehiculeId: _vehiculeId!,
        conducteurId: _conducteurId!,
        dateHeure: dateIso,
        kilometrage: kilometrage,
        litres: litres,
        prixUnitaire: prix,
        exclureId: _bonEnEdition?.id,
      );

      if (doublon) {
        if (!mounted) return;
        _afficherMessage(
          numeroNormalise != null
              ? 'Doublon détecté : le bon $numeroNormalise ou un plein identique existe déjà.'
              : 'Doublon détecté : un plein identique existe déjà pour cette date.',
          erreur: true,
        );
        return;
      }

      final bon = BonCarburant(
        id: _bonEnEdition?.id,
        syncId: _bonEnEdition?.syncId ?? const Uuid().v4(),
        numeroBon: numeroNormalise,
        stationId: _stationId!,
        conducteurId: _conducteurId!,
        vehiculeId: _vehiculeId!,
        dateHeure: dateIso,
        kilometrage: kilometrage,
        typeCarburant: _typeCarburant,
        litres: litres,
        prixUnitaire: prix,
        montantTotal: montantFinal,
        statut:
            _bonEnEdition?.statut ??
            (widget.conducteurId == null ? 'cree' : 'en_attente_validation'),
        cheminImage: _cheminImage ?? _bonEnEdition?.cheminImage,
        imageUrl: _bonEnEdition?.imageUrl,
      );

      final estModification = _bonEnEdition != null;
      if (estModification) {
        await _bonRepository.modifierBon(bon);
      } else {
        await _bonRepository.ajouterBon(bon);
      }

      // Mettre à jour le kilométrage du véhicule s'il a progressé
      if (kilometrage > vehicule.kilometrage) {
        await _vehiculeRepository.modifierVehicule(
          Vehicule(
            id: vehicule.id,
            syncId: vehicule.syncId,
            immatriculation: vehicule.immatriculation,
            marque: vehicule.marque,
            modele: vehicule.modele,
            type: vehicule.type,
            carburant: vehicule.carburant,
            capaciteReservoir: vehicule.capaciteReservoir,
            kilometrage: kilometrage,
            etat: vehicule.etat,
          ),
        );
      }

      if (!mounted) return;

      _viderFormulaire();
      await _chargerDonnees();

      if (!mounted) return;

      _afficherMessage(
        estModification
            ? 'Bon de carburant modifié avec succès.'
            : 'Bon de carburant enregistré avec succès.',
      );
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    } finally {
      if (mounted) {
        setState(() => _enregistrement = false);
      }
    }
  }

  void _viderFormulaire() {
    _formKey.currentState?.reset();

    _numeroController.clear();
    _kilometrageController.clear();
    _litresController.clear();
    _prixController.clear();
    _montantController.clear();

    setState(() {
      _bonEnEdition = null;
      _stationId = null;
      _conducteurId = widget.conducteurId;
      _vehiculeId = null;
      _dateHeure = DateTime.now();
      _typeCarburant = 'Gasoil';
      _montantSaisiManuellement = false;
      _cheminImage = null;
      _texteOcrBrut = null;
    });
  }

  /// Propose de choisir entre la caméra et la galerie pour scanner un ticket.
  Future<void> _ouvrirChoixScan() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Scanner un ticket de carburant',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'L’OCR pré-remplira le formulaire. Vous pourrez vérifier et corriger chaque champ.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  child: Icon(Icons.camera_alt_outlined),
                ),
                title: const Text('Prendre une photo (Caméra)'),
                subtitle: const Text('Photographier directement le ticket'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  child: Icon(Icons.photo_library_outlined),
                ),
                title: const Text('Choisir dans la galerie'),
                subtitle: const Text('Sélectionner une image existante'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;
    await _scannerAvecSource(source);
  }

  Future<void> _scannerAvecSource(ImageSource source) async {
    setState(() => _analyseOcrEnCours = true);

    try {
      final cheminSauvegarde = await OcrService.instance
          .choisirEtSauvegarderImage(source);
      if (cheminSauvegarde == null || !mounted) return;

      setState(() => _cheminImage = cheminSauvegarde);

      final resultat = await OcrService.instance.analyserTicket(
        cheminSauvegarde,
      );
      if (!mounted) return;

      _appliquerResultatOcr(resultat);

      final nb = resultat.nombreChampsDetectes;
      if (nb > 0) {
        AppSnackBar.succes(
          context,
          '$nb champ(s) détecté(s). Vérifiez et corrigez avant d’enregistrer.',
        );
      } else {
        AppSnackBar.avertissement(
          context,
          'Aucun champ lisible détecté. Vous pouvez saisir les valeurs manuellement.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Erreur lors du scan OCR : $e');
    } finally {
      if (mounted) {
        setState(() => _analyseOcrEnCours = false);
      }
    }
  }

  void _appliquerResultatOcr(ResultatOcrBon resultat) {
    final stationsCibles = _bonEnEdition != null
        ? _toutesStations
        : _stationsActives;

    int? stationDetectee;
    if (resultat.stationTexte != null) {
      final cible = OcrService.normaliser(resultat.stationTexte!);
      for (final s in stationsCibles) {
        final nomNorm = OcrService.normaliser(s.nom);
        final villeNorm = s.localisation != null
            ? OcrService.normaliser(s.localisation!)
            : '';
        if (cible.contains(nomNorm) ||
            nomNorm.contains(cible) ||
            (villeNorm.isNotEmpty && cible.contains(villeNorm))) {
          stationDetectee = s.id;
          break;
        }
      }
    }

    int? vehiculeDetecte;
    if (resultat.plaque != null) {
      final plaqueCible = resultat.plaque!
          .replaceAll(RegExp(r'[\s\-]'), '')
          .toUpperCase();
      for (final v in _vehicules) {
        final plaqueVehicule = v.immatriculation
            .replaceAll(RegExp(r'[\s\-]'), '')
            .toUpperCase();
        if (plaqueVehicule == plaqueCible) {
          vehiculeDetecte = v.id;
          break;
        }
      }
    }

    int? conducteurDetecte;
    if (resultat.conducteurTexte != null) {
      final cible = OcrService.normaliser(resultat.conducteurTexte!);
      for (final c in _conducteurs) {
        final nomNorm = OcrService.normaliser(c.nom);
        final prenomNorm = OcrService.normaliser(c.prenom);
        if (cible.contains(nomNorm) && cible.contains(prenomNorm)) {
          conducteurDetecte = c.id;
          break;
        }
      }
    }

    setState(() {
      _texteOcrBrut = resultat.texteBrut;
      if (resultat.montantTotal != null) {
        _montantSaisiManuellement = true;
      }
      if (stationDetectee != null) _stationId = stationDetectee;
      if (vehiculeDetecte != null) _vehiculeId = vehiculeDetecte;
      if (widget.conducteurId == null && conducteurDetecte != null) {
        _conducteurId = conducteurDetecte;
      }
      if (resultat.dateHeure != null) _dateHeure = resultat.dateHeure!;
      if (resultat.numeroBon != null) {
        _numeroController.text = resultat.numeroBon!;
      }
      if (resultat.kilometrage != null) {
        _kilometrageController.text = resultat.kilometrage!.toStringAsFixed(0);
      }
      if (resultat.typeCarburant != null) {
        _typeCarburant = resultat.typeCarburant!;
      }
      if (resultat.litres != null) {
        _litresController.text = resultat.litres!.toStringAsFixed(2);
      }
      if (resultat.prixUnitaire != null) {
        _prixController.text = resultat.prixUnitaire!.toStringAsFixed(0);
      }
      if (resultat.montantTotal != null) {
        _montantController.text = resultat.montantTotal!.toStringAsFixed(0);
      }
    });
  }

  void _afficherTexteOcr() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Texte détecté (OCR)'),
        content: SingleChildScrollView(
          child: SelectableText(
            _texteOcrBrut == null || _texteOcrBrut!.trim().isEmpty
                ? 'Aucun texte brut disponible.'
                : _texteOcrBrut!,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Station? _trouverStation(int id) {
    final res = _toutesStations.where((s) => s.id == id);
    return res.isEmpty ? null : res.first;
  }

  Conducteur? _trouverConducteur(int id) {
    final res = _conducteurs.where((c) => c.id == id);
    return res.isEmpty ? null : res.first;
  }

  Vehicule? _trouverVehicule(int id) {
    final res = _vehicules.where((v) => v.id == id);
    return res.isEmpty ? null : res.first;
  }

  String _nomConducteur(int id) {
    final c = _trouverConducteur(id);
    return c == null ? 'Conducteur inconnu' : '${c.prenom} ${c.nom}';
  }

  String _nomVehicule(int id) {
    final v = _trouverVehicule(id);
    return v == null
        ? 'Véhicule inconnu'
        : '${v.marque} ${v.modele} (${v.immatriculation})';
  }

  String _nomStation(int id) {
    final s = _trouverStation(id);
    return s == null ? 'Station inconnue' : s.nom;
  }

  List<BonCarburant> get _bonsFiltresRecherche {
    if (_texteRecherche.isEmpty) return _bons;
    final requete = _texteRecherche.toLowerCase();

    return _bons.where((bon) {
      final numero = (bon.numeroBon ?? '').toLowerCase();
      final station = _nomStation(bon.stationId).toLowerCase();
      final conducteur = _nomConducteur(bon.conducteurId).toLowerCase();
      final vehicule = _nomVehicule(bon.vehiculeId).toLowerCase();
      return numero.contains(requete) ||
          station.contains(requete) ||
          conducteur.contains(requete) ||
          vehicule.contains(requete);
    }).toList();
  }

  bool get _filtresActifs =>
      _filtreStationId != null ||
      _filtreConducteurId != null ||
      _filtreVehiculeId != null ||
      _filtreStatut != null ||
      _filtreDateDebut != null ||
      _filtreDateFin != null;

  void _reinitialiserFiltres() {
    setState(() {
      _filtreStationId = null;
      _filtreConducteurId = widget.conducteurId;
      _filtreVehiculeId = null;
      _filtreStatut = null;
      _filtreDateDebut = null;
      _filtreDateFin = null;
      _rechercheController.clear();
    });
    _chargerDonnees();
  }

  Future<void> _choisirDateFiltre({required bool estDebut}) async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          (estDebut ? _filtreDateDebut : _filtreDateFin) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;

    setState(() {
      if (estDebut) {
        _filtreDateDebut = date;
      } else {
        _filtreDateFin = date;
      }
    });
    await _chargerDonnees();
  }

  Future<void> _modifierStatut(BonCarburant bon) async {
    if (widget.conducteurId != null) return;

    final nouveauStatut = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Modifier le statut'),
        children: _statutsDisponibles.map((statut) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, statut),
            child: Text(_libelleStatut(statut)),
          );
        }).toList(),
      ),
    );

    if (nouveauStatut == null) return;

    try {
      await _bonRepository.modifierStatut(bon.id!, nouveauStatut);
      await _chargerDonnees();

      if (!mounted) return;

      _afficherMessage('Statut modifié avec succès.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    }
  }

  Future<void> _validerBon(BonCarburant bon) async {
    if (widget.conducteurId != null) return;
    try {
      await _bonRepository.modifierStatut(bon.id!, 'valide');
      await _chargerDonnees();
      if (!mounted) return;
      _afficherMessage('Bon validé avec succès.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur lors de la validation : $e', erreur: true);
    }
  }

  Future<void> _rejeterBon(BonCarburant bon) async {
    if (widget.conducteurId != null) return;
    try {
      await _bonRepository.modifierStatut(bon.id!, 'rejete');
      await _chargerDonnees();
      if (!mounted) return;
      _afficherMessage('Bon rejeté.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur lors du rejet : $e', erreur: true);
    }
  }

  Future<void> _supprimerBon(BonCarburant bon) async {
    if (widget.conducteurId != null) return;

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le bon'),
        content: const Text(
          'Voulez-vous vraiment supprimer ce bon de carburant ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmation != true) return;

    try {
      await _bonRepository.supprimerBon(bon.id!);
      if (_bonEnEdition?.id == bon.id) {
        _viderFormulaire();
      }
      await _chargerDonnees();

      if (!mounted) return;

      _afficherMessage('Bon supprimé avec succès.');
    } catch (e) {
      if (!mounted) return;
      _afficherMessage('Erreur : $e', erreur: true);
    }
  }

  void _ouvrirDetails(BonCarburant bon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BonDetailScreen(
          bon: bon,
          station: _trouverStation(bon.stationId),
          conducteur: _trouverConducteur(bon.conducteurId),
          vehicule: _trouverVehicule(bon.vehiculeId),
          libelleStatut: _libelleStatut(bon.statut),
          lectureSeule: widget.conducteurId != null,
          onModifier: () => _preparerModification(bon),
          onModifierStatut: () => _modifierStatut(bon),
          onSupprimer: () => _supprimerBon(bon),
          onValider: () => _validerBon(bon),
          onRejeter: () => _rejeterBon(bon),
        ),
      ),
    );
  }

  Widget _champTexte({
    required String label,
    required TextEditingController controller,
    required IconData icone,
    TextInputType type = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    String? Function(String?)? validateur,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        textCapitalization: capitalization,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icone),
          border: const OutlineInputBorder(),
        ),
        validator:
            validateur ??
            (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Ce champ est obligatoire.';
              }
              return null;
            },
      ),
    );
  }

  Widget _champNombre({
    required String label,
    required TextEditingController controller,
    required IconData icone,
    bool facultatif = false,
    ValueChanged<String>? onChanged,
  }) {
    return _champTexte(
      label: label,
      controller: controller,
      icone: icone,
      type: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      validateur: (value) {
        if (facultatif && (value == null || value.trim().isEmpty)) {
          return null;
        }
        final nombre = _parseNombre(value ?? '');

        if (nombre == null || nombre <= 0) {
          return 'Saisissez un nombre supérieur à zéro.';
        }

        return null;
      },
    );
  }

  Widget _listeDeroulante<T>({
    required String label,
    required int? valeur,
    required List<T> elements,
    required int? Function(T) identifiant,
    required String Function(T) nom,
    required ValueChanged<int?> changement,
    bool obligatoire = true,
  }) {
    final valeurValide =
        valeur != null && elements.any((e) => identifiant(e) == valeur)
        ? valeur
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: DropdownButtonFormField<int>(
        key: ValueKey('$label-$valeurValide-${elements.length}'),
        initialValue: valeurValide,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: elements.map((element) {
          return DropdownMenuItem<int>(
            value: identifiant(element),
            child: Text(nom(element), overflow: TextOverflow.ellipsis),
          );
        }).toList(),
        onChanged: changement,
        validator: obligatoire
            ? (value) =>
                  value == null ? 'Veuillez effectuer une sélection.' : null
            : null,
      ),
    );
  }

  Widget _construireFormulaire() {
    final stationsFormulaire = _bonEnEdition != null
        ? _toutesStations
        : _stationsActives;
    final carburantsFormulaire = [..._typesCarburant];
    if (!carburantsFormulaire.contains(_typeCarburant)) {
      carburantsFormulaire.add(_typeCarburant);
    }

    return Card(
      margin: const EdgeInsets.all(AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _bonEnEdition == null
                          ? 'Nouveau bon de carburant'
                          : 'Modifier le bon',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (_bonEnEdition != null)
                    TextButton.icon(
                      onPressed: _viderFormulaire,
                      icon: const Icon(Icons.close),
                      label: const Text('Annuler'),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Bouton Scanner un ticket (caméra / galerie + ML Kit OCR)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                child: OutlinedButton.icon(
                  onPressed: _analyseOcrEnCours ? null : _ouvrirChoixScan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.secondary,
                    side: const BorderSide(color: AppColors.secondary),
                  ),
                  icon: _analyseOcrEnCours
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.document_scanner_outlined),
                  label: Text(
                    _analyseOcrEnCours
                        ? 'Analyse OCR en cours...'
                        : 'Scanner un ticket (OCR)',
                  ),
                ),
              ),

              // Aperçu de la photo du ticket avant validation
              if (_cheminImage != null && File(_cheminImage!).existsSync()) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: Image.file(
                          File(_cheminImage!),
                          fit: BoxFit.contain,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: AppSpacing.xs,
                          children: [
                            if (_texteOcrBrut != null)
                              TextButton.icon(
                                onPressed: _afficherTexteOcr,
                                icon: const Icon(
                                  Icons.text_snippet_outlined,
                                  size: 16,
                                ),
                                label: const Text('Texte OCR'),
                              ),
                            TextButton.icon(
                              onPressed: _analyseOcrEnCours
                                  ? null
                                  : _ouvrirChoixScan,
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 16,
                              ),
                              label: const Text('Changer'),
                            ),
                            TextButton.icon(
                              onPressed: () => setState(() {
                                _cheminImage = null;
                                _texteOcrBrut = null;
                              }),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              icon: const Icon(Icons.close, size: 16),
                              label: const Text('Retirer'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              _champTexte(
                label: 'Numéro du bon (facultatif)',
                controller: _numeroController,
                icone: Icons.confirmation_number,
                capitalization: TextCapitalization.characters,
                validateur: (_) => null,
              ),

              Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: OutlinedButton.icon(
                  onPressed: _choisirDateHeure,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    'Date et heure : ${_formaterDateHeure(_dateHeure)}',
                  ),
                ),
              ),

              _listeDeroulante<Station>(
                label: 'Station-service',
                valeur: _stationId,
                elements: stationsFormulaire,
                identifiant: (s) => s.id,
                nom: (s) => s.active ? s.nom : '${s.nom} (inactive)',
                changement: (value) => setState(() => _stationId = value),
              ),

              if (widget.conducteurId == null)
                _listeDeroulante<Conducteur>(
                  label: 'Conducteur',
                  valeur: _conducteurId,
                  elements: _conducteurs,
                  identifiant: (c) => c.id,
                  nom: (c) => '${c.prenom} ${c.nom}',
                  changement: (value) => setState(() => _conducteurId = value),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Conducteur',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    child: Text(
                      _conducteurs.isEmpty
                          ? 'Profil conducteur introuvable'
                          : '${_conducteurs.first.prenom} ${_conducteurs.first.nom}',
                    ),
                  ),
                ),

              _listeDeroulante<Vehicule>(
                label: 'Véhicule',
                valeur: _vehiculeId,
                elements: _vehicules,
                identifiant: (v) => v.id,
                nom: (v) =>
                    '${v.immatriculation} - ${v.marque} (${v.capaciteReservoir.toStringAsFixed(0)} L)',
                changement: (value) => setState(() => _vehiculeId = value),
              ),

              _champNombre(
                label: 'Kilométrage actuel (km)',
                controller: _kilometrageController,
                icone: Icons.speed,
              ),

              Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('carburant-$_typeCarburant'),
                  initialValue: _typeCarburant,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Type de carburant',
                    border: OutlineInputBorder(),
                  ),
                  items: carburantsFormulaire.map((carburant) {
                    return DropdownMenuItem(
                      value: carburant,
                      child: Text(carburant),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _typeCarburant = value);
                    }
                  },
                ),
              ),

              _champNombre(
                label: 'Quantité en litres',
                controller: _litresController,
                icone: Icons.local_gas_station,
              ),

              _champNombre(
                label: 'Prix unitaire (FCFA)',
                controller: _prixController,
                icone: Icons.payments,
              ),

              _champNombre(
                label: 'Montant total (FCFA) - vérifié automatiquement',
                controller: _montantController,
                icone: Icons.receipt,
                facultatif: true,
                onChanged: (value) {
                  _montantSaisiManuellement = value.trim().isNotEmpty;
                },
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.secondary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Montant calculé',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      _formaterMontant(_montantCalcule),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _enregistrement ? null : _enregistrerBon,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _enregistrement
                        ? 'Enregistrement...'
                        : _bonEnEdition == null
                        ? 'Enregistrer le bon'
                        : 'Enregistrer les modifications',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construireFiltres() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: [
          TextField(
            controller: _rechercheController,
            decoration: InputDecoration(
              labelText: 'Rechercher (n° bon, plaque, conducteur, station)',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _texteRecherche.isNotEmpty
                  ? IconButton(
                      onPressed: () => _rechercheController.clear(),
                      icon: const Icon(Icons.clear),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              title: Text(
                _filtresActifs ? 'Filtres (actifs)' : 'Filtres avancés',
                style: TextStyle(
                  fontWeight: _filtresActifs
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
              leading: Icon(
                Icons.filter_list,
                color: _filtresActifs
                    ? AppColors.secondary
                    : AppColors.textSecondary,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              children: [
                _listeDeroulante<Station>(
                  label: 'Station',
                  valeur: _filtreStationId,
                  elements: _toutesStations,
                  identifiant: (s) => s.id,
                  nom: (s) => s.nom,
                  obligatoire: false,
                  changement: (value) {
                    setState(() => _filtreStationId = value);
                    _chargerDonnees();
                  },
                ),
                _listeDeroulante<Conducteur>(
                  label: 'Conducteur',
                  valeur: _filtreConducteurId,
                  elements: _conducteurs,
                  identifiant: (c) => c.id,
                  nom: (c) => '${c.prenom} ${c.nom}',
                  obligatoire: false,
                  changement: (value) {
                    setState(() => _filtreConducteurId = value);
                    _chargerDonnees();
                  },
                ),
                _listeDeroulante<Vehicule>(
                  label: 'Véhicule',
                  valeur: _filtreVehiculeId,
                  elements: _vehicules,
                  identifiant: (v) => v.id,
                  nom: (v) => '${v.immatriculation} - ${v.marque}',
                  obligatoire: false,
                  changement: (value) {
                    setState(() => _filtreVehiculeId = value);
                    _chargerDonnees();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey('filtre-statut-$_filtreStatut'),
                    initialValue: _filtreStatut,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Statut',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tous les statuts'),
                      ),
                      ..._statutsDisponibles.map(
                        (s) => DropdownMenuItem<String?>(
                          value: s,
                          child: Text(_libelleStatut(s)),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _filtreStatut = value);
                      _chargerDonnees();
                    },
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _choisirDateFiltre(estDebut: true),
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text(
                          _filtreDateDebut == null
                              ? 'Du...'
                              : _formaterDate(_filtreDateDebut!),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _choisirDateFiltre(estDebut: false),
                        icon: const Icon(Icons.date_range, size: 18),
                        label: Text(
                          _filtreDateFin == null
                              ? 'Au...'
                              : _formaterDate(_filtreDateFin!),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _reinitialiserFiltres,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Réinitialiser les filtres'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireListeBons() {
    final bonsAffiches = _bonsFiltresRecherche;

    if (bonsAffiches.isEmpty) {
      return AppEmptyState(
        icone: Icons.receipt_long_outlined,
        titre: _filtresActifs || _texteRecherche.isNotEmpty
            ? 'Aucun bon correspondant'
            : 'Aucun bon enregistré',
        description: _filtresActifs || _texteRecherche.isNotEmpty
            ? 'Modifiez vos critères de recherche ou réinitialisez les filtres.'
            : 'Remplissez le formulaire ci-dessus pour enregistrer un plein.',
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: bonsAffiches.map((bon) {
          final couleur = _couleurStatut(bon.statut);

          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _ouvrirDetails(bon),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: couleur.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: couleur,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bon.numeroBon == null || bon.numeroBon!.isEmpty
                                    ? 'Bon #${bon.id}'
                                    : bon.numeroBon!,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formaterDateHeureIso(bon.dateHeure),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formaterMontant(bon.montantTotal),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              '${bon.litres.toStringAsFixed(2)} L',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (widget.conducteurId == null)
                          PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'detail') {
                                _ouvrirDetails(bon);
                              } else if (action == 'modifier') {
                                _preparerModification(bon);
                              } else if (action == 'statut') {
                                _modifierStatut(bon);
                              } else if (action == 'supprimer') {
                                _supprimerBon(bon);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'detail',
                                child: Row(
                                  children: [
                                    Icon(Icons.visibility_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Voir détails'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'modifier',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Modifier'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'statut',
                                child: Row(
                                  children: [
                                    Icon(Icons.flag_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Modifier le statut'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'supprimer',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: AppColors.error,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Supprimer',
                                      style: TextStyle(color: AppColors.error),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${_nomStation(bon.stationId)} • ${bon.typeCarburant}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_nomConducteur(bon.conducteurId)} • ${_nomVehicule(bon.vehiculeId)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: _libelleStatut(bon.statut),
                          couleur: couleur,
                        ),
                        SyncStatusBadge(statutSync: bon.statutSync),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.conducteurId == null ? 'Bons de carburant' : 'Nouveau bon',
        ),
        actions: [
          IconButton(
            onPressed: _chargerDonnees,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _chargerDonnees,
              child: ListView(
                controller: _scrollController,
                children: [
                  if (widget.conducteurId != null &&
                      (_stationsActives.isEmpty || _vehicules.isEmpty))
                    Card(
                      margin: const EdgeInsets.all(AppSpacing.lg),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                _vehicules.isEmpty
                                    ? 'Aucun véhicule actif ne vous est affecté. Contactez un gestionnaire avant de créer un bon.'
                                    : 'Aucune station active n’est disponible. Contactez un gestionnaire.',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if ((_stationsActives.isEmpty &&
                          _bonEnEdition == null) ||
                      _conducteurs.isEmpty ||
                      _vehicules.isEmpty)
                    const Card(
                      margin: EdgeInsets.all(AppSpacing.lg),
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: AppColors.warning),
                            SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'Ajoutez au moins une station active, un conducteur et un véhicule avant de créer un bon.',
                                style: TextStyle(color: AppColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    _construireFormulaire(),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: AppSectionHeader(
                      titre:
                          'Bons enregistrés (${_bonsFiltresRecherche.length})',
                    ),
                  ),

                  if (widget.conducteurId == null) _construireFiltres(),
                  const SizedBox(height: AppSpacing.md),
                  _construireListeBons(),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
    );
  }
}
