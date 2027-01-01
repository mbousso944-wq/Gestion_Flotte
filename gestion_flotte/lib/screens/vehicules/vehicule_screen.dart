import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/affectation.dart';
import '../../models/conducteur.dart';
import '../../models/vehicule.dart';
import '../../repositories/affectation_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/vehicule_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/status_badge.dart';
import 'vehicule_detail_screen.dart';

class VehiculeScreen extends StatefulWidget {
  const VehiculeScreen({super.key});

  @override
  State<VehiculeScreen> createState() => _VehiculeScreenState();
}

class _VehiculeFormulaireDialog extends StatefulWidget {
  final Vehicule? vehicule;

  const _VehiculeFormulaireDialog({this.vehicule});

  @override
  State<_VehiculeFormulaireDialog> createState() =>
      _VehiculeFormulaireDialogState();
}

class _VehiculeFormulaireDialogState extends State<_VehiculeFormulaireDialog> {
  final _formulaireKey = GlobalKey<FormState>();
  late final TextEditingController _immatriculationController;
  late final TextEditingController _marqueController;
  late final TextEditingController _modeleController;
  late final TextEditingController _capaciteController;
  late final TextEditingController _kilometrageController;

  final _typesVehicule = ['Voiture', 'Camionnette', 'Camion'];
  final _carburantsVehicule = ['Gasoil', 'Super sans plomb', 'Autre'];
  final _etatsVehicule = ['Actif', 'Immobilisé', 'En maintenance'];

  late String _typeSelectionne;
  late String _carburantSelectionne;
  late String _etatSelectionne;

  @override
  void initState() {
    super.initState();
    final vehicule = widget.vehicule;
    _immatriculationController = TextEditingController(
      text: vehicule?.immatriculation ?? '',
    );
    _marqueController = TextEditingController(text: vehicule?.marque ?? '');
    _modeleController = TextEditingController(text: vehicule?.modele ?? '');
    _capaciteController = TextEditingController(
      text: vehicule?.capaciteReservoir.toString() ?? '',
    );
    _kilometrageController = TextEditingController(
      text: vehicule?.kilometrage.toString() ?? '',
    );

    _typeSelectionne = vehicule?.type ?? 'Voiture';
    _carburantSelectionne = vehicule?.carburant ?? 'Gasoil';
    _etatSelectionne = vehicule?.etat ?? 'Actif';

    if (!_typesVehicule.contains(_typeSelectionne)) {
      _typesVehicule.add(_typeSelectionne);
    }
    if (!_carburantsVehicule.contains(_carburantSelectionne)) {
      _carburantsVehicule.add(_carburantSelectionne);
    }
    if (!_etatsVehicule.contains(_etatSelectionne)) {
      _etatsVehicule.add(_etatSelectionne);
    }
  }

  @override
  void dispose() {
    _immatriculationController.dispose();
    _marqueController.dispose();
    _modeleController.dispose();
    _capaciteController.dispose();
    _kilometrageController.dispose();
    super.dispose();
  }

  double? _lireNombre(String? valeur) =>
      double.tryParse(valeur?.replaceAll(',', '.') ?? '');

  void _validerEtFermer() {
    if (!_formulaireKey.currentState!.validate()) return;

    final vehicule = widget.vehicule;
    Navigator.of(context).pop(
      Vehicule(
        id: vehicule?.id,
        syncId: vehicule?.syncId ?? const Uuid().v4(),
        immatriculation: _immatriculationController.text.trim().toUpperCase(),
        marque: _marqueController.text.trim(),
        modele: _modeleController.text.trim(),
        type: _typeSelectionne,
        carburant: _carburantSelectionne,
        capaciteReservoir: _lireNombre(_capaciteController.text)!,
        kilometrage: _lireNombre(_kilometrageController.text)!,
        etat: _etatSelectionne,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vehicule = widget.vehicule;

    return AlertDialog(
      title: Text(
        vehicule == null ? 'Ajouter un véhicule' : 'Modifier le véhicule',
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formulaireKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _immatriculationController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Immatriculation',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez saisir l’immatriculation.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _marqueController,
                  decoration: const InputDecoration(
                    labelText: 'Marque',
                    prefixIcon: Icon(Icons.branding_watermark_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez saisir la marque.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _modeleController,
                  decoration: const InputDecoration(
                    labelText: 'Modèle',
                    prefixIcon: Icon(Icons.directions_car_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez saisir le modèle.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _typeSelectionne,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Type de véhicule',
                  ),
                  items: _typesVehicule
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _typeSelectionne = value);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _carburantSelectionne,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Type de carburant',
                  ),
                  items: _carburantsVehicule
                      .map(
                        (carburant) => DropdownMenuItem(
                          value: carburant,
                          child: Text(carburant),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _carburantSelectionne = value);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _capaciteController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Capacité du réservoir (L)',
                    prefixIcon: Icon(Icons.local_gas_station_outlined),
                  ),
                  validator: (value) {
                    final nombre = _lireNombre(value);
                    if (nombre == null || nombre <= 0) {
                      return 'Saisissez une capacité valide.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _kilometrageController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Kilométrage actuel (km)',
                    prefixIcon: Icon(Icons.speed_outlined),
                  ),
                  validator: (value) {
                    final nombre = _lireNombre(value);
                    if (nombre == null || nombre < 0) {
                      return 'Saisissez un kilométrage valide.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _etatSelectionne,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'État du véhicule',
                  ),
                  items: _etatsVehicule
                      .map(
                        (etat) =>
                            DropdownMenuItem(value: etat, child: Text(etat)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _etatSelectionne = value);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _validerEtFermer,
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _VehiculeScreenState extends State<VehiculeScreen> {
  final VehiculeRepository _repository = VehiculeRepository();
  final AffectationRepository _affectationRepository = AffectationRepository();
  final ConducteurRepository _conducteurRepository = ConducteurRepository();
  final TextEditingController _rechercheController = TextEditingController();

  List<Vehicule> _vehicules = [];
  List<Affectation> _affectations = [];
  List<Conducteur> _conducteurs = [];
  String _recherche = '';
  String _filtreEtat = 'Tous';
  String _filtreType = 'Tous';
  String _filtreCarburant = 'Tous';
  String _filtreAffectation = 'Tous';
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    _rechercheController.addListener(() {
      if (mounted) {
        setState(() => _recherche = _rechercheController.text.trim());
      }
    });
    chargerVehicules();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> chargerVehicules() async {
    try {
      final resultats = await Future.wait([
        _repository.obtenirVehicules(),
        _affectationRepository.obtenirAffectations(),
        _conducteurRepository.obtenirConducteurs(),
      ]);

      if (!mounted) return;

      setState(() {
        _vehicules = resultats[0] as List<Vehicule>;
        _affectations = resultats[1] as List<Affectation>;
        _conducteurs = resultats[2] as List<Conducteur>;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
  }

  List<Vehicule> get _vehiculesFiltres {
    final q = _recherche.toLowerCase();
    return _vehicules.where((v) {
      final correspondRecherche =
          q.isEmpty ||
          v.immatriculation.toLowerCase().contains(q) ||
          v.marque.toLowerCase().contains(q) ||
          v.modele.toLowerCase().contains(q) ||
          v.type.toLowerCase().contains(q);
      final correspondEtat = switch (_filtreEtat) {
        'Actifs' => v.etat == 'Actif' || v.etat == 'Disponible',
        'En maintenance' => v.etat == 'En maintenance',
        'Immobilisés' => v.etat == 'Immobilisé' || v.etat == 'Hors service',
        'Tous' => true,
        _ => v.etat == _filtreEtat,
      };
      final correspondAffectation = switch (_filtreAffectation) {
        'Affectés' => _estAffecte(v),
        'Non affectés' => !_estAffecte(v),
        _ => true,
      };

      return correspondRecherche &&
          correspondEtat &&
          (_filtreType == 'Tous' || v.type == _filtreType) &&
          (_filtreCarburant == 'Tous' || v.carburant == _filtreCarburant) &&
          correspondAffectation;
    }).toList();
  }

  bool _estAffecte(Vehicule vehicule) => _affectations.any(
    (affectation) =>
        affectation.vehiculeId == vehicule.id && affectation.dateFin == null,
  );

  Conducteur? _conducteurAffecte(Vehicule vehicule) {
    final affectationsActives = _affectations.where(
      (affectation) =>
          affectation.vehiculeId == vehicule.id && affectation.dateFin == null,
    );
    if (affectationsActives.isEmpty) return null;
    final conducteurId = affectationsActives.first.conducteurId;
    final conducteurs = _conducteurs.where((c) => c.id == conducteurId);
    return conducteurs.isEmpty ? null : conducteurs.first;
  }

  int get _nombreFiltresActifs => [
    _filtreEtat != 'Tous',
    _filtreType != 'Tous',
    _filtreCarburant != 'Tous',
    _filtreAffectation != 'Tous',
  ].where((actif) => actif).length;

  bool get _aFiltresOuRecherche =>
      _recherche.isNotEmpty || _nombreFiltresActifs > 0;

  List<String> _valeursDistinctes(Iterable<String> valeurs) {
    final triees = valeurs.toSet().toList()..sort();
    return ['Tous', ...triees];
  }

  Future<void> _ouvrirFiltres() async {
    final resultat = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        var etat = _filtreEtat;
        var type = _filtreType;
        var carburant = _filtreCarburant;
        var affectation = _filtreAffectation;

        Widget filtre({
          required String titre,
          required String valeur,
          required List<String> options,
          required ValueChanged<String?> onChanged,
        }) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: DropdownButtonFormField<String>(
              initialValue: valeur,
              isExpanded: true,
              decoration: InputDecoration(labelText: titre),
              items: options
                  .map(
                    (option) =>
                        DropdownMenuItem(value: option, child: Text(option)),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          );
        }

        return StatefulBuilder(
          builder: (context, setModalState) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Filtrer la flotte',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    filtre(
                      titre: 'État',
                      valeur: etat,
                      options: [
                        'Tous',
                        'Actifs',
                        'En maintenance',
                        'Immobilisés',
                        ..._valeursDistinctes(_vehicules.map((v) => v.etat))
                            .where(
                              (option) =>
                                  option != 'Tous' &&
                                  ![
                                    'Actif',
                                    'Disponible',
                                    'Immobilisé',
                                    'Hors service',
                                    'En maintenance',
                                  ].contains(option),
                            ),
                      ],
                      onChanged: (value) {
                        if (value != null) setModalState(() => etat = value);
                      },
                    ),
                    filtre(
                      titre: 'Type de véhicule',
                      valeur: type,
                      options: _valeursDistinctes(
                        _vehicules.map((v) => v.type),
                      ),
                      onChanged: (value) {
                        if (value != null) setModalState(() => type = value);
                      },
                    ),
                    filtre(
                      titre: 'Carburant',
                      valeur: carburant,
                      options: _valeursDistinctes(
                        _vehicules.map((v) => v.carburant),
                      ),
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => carburant = value);
                        }
                      },
                    ),
                    filtre(
                      titre: 'Affectation',
                      valeur: affectation,
                      options: const ['Tous', 'Affectés', 'Non affectés'],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => affectation = value);
                        }
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context, {
                              'etat': 'Tous',
                              'type': 'Tous',
                              'carburant': 'Tous',
                              'affectation': 'Tous',
                            }),
                            child: const Text('Effacer'),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context, {
                              'etat': etat,
                              'type': type,
                              'carburant': carburant,
                              'affectation': affectation,
                            }),
                            child: const Text('Afficher les véhicules'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (resultat == null || !mounted) return;
    setState(() {
      _filtreEtat = resultat['etat']!;
      _filtreType = resultat['type']!;
      _filtreCarburant = resultat['carburant']!;
      _filtreAffectation = resultat['affectation']!;
    });
  }

  void _effacerFiltres() {
    _rechercheController.clear();
    setState(() {
      _filtreEtat = 'Tous';
      _filtreType = 'Tous';
      _filtreCarburant = 'Tous';
      _filtreAffectation = 'Tous';
    });
  }

  Color _couleurEtat(String etat) {
    switch (etat) {
      case 'Actif':
      case 'Disponible':
        return AppColors.success;
      case 'En maintenance':
        return AppColors.warning;
      case 'Immobilisé':
      case 'Hors service':
        return AppColors.error;
      default:
        return AppColors.secondary;
    }
  }

  IconData _iconeType(String type) {
    switch (type) {
      case 'Camion':
        return Icons.local_shipping_outlined;
      case 'Camionnette':
        return Icons.airport_shuttle_outlined;
      default:
        return Icons.directions_car_outlined;
    }
  }

  Future<void> ouvrirFormulaire({Vehicule? vehicule}) async {
    final resultat = await showDialog<Vehicule>(
      context: context,
      builder: (_) => _VehiculeFormulaireDialog(vehicule: vehicule),
    );

    if (resultat != null && mounted) {
      try {
        if (vehicule == null) {
          await _repository.ajouterVehicule(resultat);
        } else {
          await _repository.modifierVehicule(resultat);
        }
      } catch (e) {
        if (!mounted) return;
        AppSnackBar.erreur(context, 'Erreur : $e');
        return;
      }

      await chargerVehicules();
      if (!mounted) return;
      AppSnackBar.succes(
        context,
        vehicule == null
            ? 'Véhicule ajouté avec succès.'
            : 'Véhicule modifié avec succès.',
      );
    }
  }

  Future<void> supprimerVehicule(Vehicule vehicule) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le véhicule'),
        content: Text(
          'Voulez-vous vraiment supprimer le véhicule ${vehicule.immatriculation} ?',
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
      await _repository.supprimerVehicule(vehicule.id!);
      await chargerVehicules();
      if (!mounted) return;
      AppSnackBar.succes(context, 'Véhicule supprimé avec succès.');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Suppression impossible : $e');
    }
  }

  Widget _infoChip(IconData icone, String texte) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          texte,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _carteVehicule(Vehicule vehicule) {
    final couleurEtat = _couleurEtat(vehicule.etat);
    final conducteurAffecte = _conducteurAffecte(vehicule);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => VehiculeDetailScreen(vehicule: vehicule),
            ),
          );
          await chargerVehicules();
        },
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
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      _iconeType(vehicule.type),
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Plaque mise en évidence
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            vehicule.immatriculation,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${vehicule.marque} ${vehicule.modele}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => ouvrirFormulaire(vehicule: vehicule),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    color: AppColors.secondary,
                    tooltip: 'Modifier',
                  ),
                  IconButton(
                    onPressed: () => supprimerVehicule(vehicule),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    color: AppColors.error,
                    tooltip: 'Supprimer',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  _infoChip(Icons.category_outlined, vehicule.type),
                  _infoChip(
                    Icons.local_gas_station_outlined,
                    vehicule.carburant,
                  ),
                  _infoChip(
                    Icons.speed_outlined,
                    '${vehicule.kilometrage.toStringAsFixed(0)} km',
                  ),
                  _infoChip(
                    Icons.opacity_outlined,
                    '${vehicule.capaciteReservoir.toStringAsFixed(0)} L',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  StatusBadge(label: vehicule.etat, couleur: couleurEtat),
                  SyncStatusBadge(statutSync: vehicule.statutSync),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    conducteurAffecte == null
                        ? Icons.person_off_outlined
                        : Icons.person_outline,
                    size: 17,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      conducteurAffecte != null
                          ? '${conducteurAffecte.prenom} ${conducteurAffecte.nom}'
                          : 'Aucun conducteur affecté',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Text(
                    'Voir détails',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: AppColors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _carteResume(String titre, int valeur, IconData icone, Color couleur) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              Icon(icone, color: couleur, size: 20),
              const SizedBox(height: 4),
              Text(
                '$valeur',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                titre,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filtreEtatRapide(String valeur, String libelle) {
    return ChoiceChip(
      label: Text(libelle),
      selected: _filtreEtat == valeur,
      onSelected: (_) => setState(() => _filtreEtat = valeur),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liste = _vehiculesFiltres;
    final actifs = _vehicules
        .where((v) => v.etat == 'Actif' || v.etat == 'Disponible')
        .length;
    final maintenance = _vehicules
        .where((v) => v.etat == 'En maintenance')
        .length;
    final immobilises = _vehicules
        .where((v) => v.etat == 'Immobilisé' || v.etat == 'Hors service')
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flotte'),
        actions: [
          IconButton(
            onPressed: chargerVehicules,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_vehicules.length} véhicule${_vehicules.length > 1 ? 's' : ''} dans votre parc',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          _carteResume(
                            'Actifs',
                            actifs,
                            Icons.check_circle_outline,
                            AppColors.success,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _carteResume(
                            'Maintenance',
                            maintenance,
                            Icons.build_outlined,
                            AppColors.warning,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _carteResume(
                            'Immobilisés',
                            immobilises,
                            Icons.error_outline,
                            AppColors.error,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _rechercheController,
                              decoration: InputDecoration(
                                hintText: 'Plaque, marque, modèle...',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _recherche.isNotEmpty
                                    ? IconButton(
                                        onPressed: () =>
                                            _rechercheController.clear(),
                                        icon: const Icon(Icons.clear),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Badge(
                            isLabelVisible: _nombreFiltresActifs > 0,
                            label: Text('$_nombreFiltresActifs'),
                            child: IconButton.filledTonal(
                              onPressed: _ouvrirFiltres,
                              tooltip: 'Filtres avancés',
                              icon: const Icon(Icons.tune),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _filtreEtatRapide('Tous', 'Tous'),
                            const SizedBox(width: AppSpacing.sm),
                            _filtreEtatRapide('Actifs', 'Actifs'),
                            const SizedBox(width: AppSpacing.sm),
                            _filtreEtatRapide('En maintenance', 'Maintenance'),
                            const SizedBox(width: AppSpacing.sm),
                            _filtreEtatRapide('Immobilisés', 'Immobilisés'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: liste.isEmpty
                      ? AppEmptyState(
                          icone: Icons.directions_car_outlined,
                          titre: _aFiltresOuRecherche
                              ? 'Aucun véhicule trouvé'
                              : 'Aucun véhicule enregistré',
                          description: _aFiltresOuRecherche
                              ? 'Modifiez vos filtres ou votre recherche.'
                              : 'Ajoutez votre premier véhicule pour démarrer.',
                          actionLabel: _aFiltresOuRecherche
                              ? 'Effacer les filtres'
                              : 'Ajouter un véhicule',
                          onAction: _aFiltresOuRecherche
                              ? _effacerFiltres
                              : () => ouvrirFormulaire(),
                        )
                      : RefreshIndicator(
                          onRefresh: chargerVehicules,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              88,
                            ),
                            itemCount: liste.length,
                            itemBuilder: (context, index) =>
                                _carteVehicule(liste[index]),
                          ),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ouvrirFormulaire(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}
