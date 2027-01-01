import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/vehicule.dart';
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
  final TextEditingController _rechercheController = TextEditingController();

  List<Vehicule> _vehicules = [];
  String _recherche = '';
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
      final resultat = await _repository.obtenirVehicules();

      if (!mounted) return;

      setState(() {
        _vehicules = resultat;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
  }

  List<Vehicule> get _vehiculesFiltres {
    if (_recherche.isEmpty) return _vehicules;
    final q = _recherche.toLowerCase();
    return _vehicules.where((v) {
      return v.immatriculation.toLowerCase().contains(q) ||
          v.marque.toLowerCase().contains(q) ||
          v.modele.toLowerCase().contains(q) ||
          v.type.toLowerCase().contains(q);
    }).toList();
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
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final liste = _vehiculesFiltres;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Véhicules'),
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
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    controller: _rechercheController,
                    decoration: InputDecoration(
                      labelText: 'Rechercher (plaque, marque, modèle)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _recherche.isNotEmpty
                          ? IconButton(
                              onPressed: () => _rechercheController.clear(),
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: liste.isEmpty
                      ? AppEmptyState(
                          icone: Icons.directions_car_outlined,
                          titre: _recherche.isNotEmpty
                              ? 'Aucun véhicule trouvé'
                              : 'Aucun véhicule enregistré',
                          description: _recherche.isNotEmpty
                              ? 'Essayez une autre immatriculation ou marque.'
                              : 'Ajoutez votre premier véhicule pour démarrer.',
                          actionLabel: _recherche.isEmpty
                              ? 'Ajouter un véhicule'
                              : null,
                          onAction: _recherche.isEmpty
                              ? () => ouvrirFormulaire()
                              : null,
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
