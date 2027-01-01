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
import '../../widgets/app_section_header.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/status_badge.dart';

class AffectationScreen extends StatefulWidget {
  const AffectationScreen({super.key});

  @override
  State<AffectationScreen> createState() => _AffectationScreenState();
}

class _AffectationScreenState extends State<AffectationScreen> {
  final ConducteurRepository _conducteurRepository = ConducteurRepository();
  final VehiculeRepository _vehiculeRepository = VehiculeRepository();
  final AffectationRepository _affectationRepository = AffectationRepository();

  List<Conducteur> _conducteurs = [];
  List<Vehicule> _vehicules = [];
  List<Affectation> _affectations = [];

  Conducteur? _conducteurSelectionne;
  Vehicule? _vehiculeSelectionne;
  DateTime? _dateDebut = DateTime.now();

  bool _chargement = true;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    chargerDonnees();
  }

  Future<void> chargerDonnees() async {
    try {
      final resultats = await Future.wait([
        _conducteurRepository.obtenirConducteurs(),
        _vehiculeRepository.obtenirVehicules(),
        _affectationRepository.obtenirAffectations(),
      ]);

      if (!mounted) return;

      final affectations = resultats[2] as List<Affectation>;
      final conducteursDisponibles = (resultats[0] as List<Conducteur>)
          .where(
            (conducteur) => !affectations.any(
              (affectation) =>
                  affectation.conducteurId == conducteur.id &&
                  affectation.dateFin == null,
            ),
          )
          .toList();
      final vehiculesDisponibles = (resultats[1] as List<Vehicule>)
          .where(
            (vehicule) =>
                (vehicule.etat == 'Actif' ||
                    vehicule.etat == 'Disponible') &&
                !affectations.any(
                  (affectation) =>
                      affectation.vehiculeId == vehicule.id &&
                      affectation.dateFin == null,
                ),
          )
          .toList();

      setState(() {
        _conducteurs = conducteursDisponibles;
        _vehicules = vehiculesDisponibles;
        _affectations = affectations;
        if (_conducteurSelectionne != null &&
            !_conducteurs.any((c) => c.id == _conducteurSelectionne!.id)) {
          _conducteurSelectionne = null;
        }
        if (_vehiculeSelectionne != null &&
            !_vehicules.any((v) => v.id == _vehiculeSelectionne!.id)) {
          _vehiculeSelectionne = null;
        }
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
  }

  String _formaterDate(DateTime date) {
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(date.day)}/${d(date.month)}/${date.year}';
  }

  String _formaterDateIso(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    return _formaterDate(date);
  }

  String _nomConducteur(int id) {
    final res = _conducteurs.where((c) => c.id == id);
    if (res.isEmpty) return 'Conducteur inconnu';
    return '${res.first.prenom} ${res.first.nom}';
  }

  String _libelleVehicule(int id) {
    final res = _vehicules.where((v) => v.id == id);
    if (res.isEmpty) return 'Véhicule inconnu';
    final v = res.first;
    return '${v.immatriculation} • ${v.marque} ${v.modele}';
  }

  Future<void> choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateDebut ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (date != null) {
      setState(() => _dateDebut = date);
    }
  }

  Future<void> enregistrerAffectation() async {
    if (_conducteurSelectionne == null ||
        _vehiculeSelectionne == null ||
        _dateDebut == null) {
      AppSnackBar.avertissement(context, 'Veuillez remplir tous les champs.');
      return;
    }

    setState(() => _enregistrement = true);

    try {
      final affectation = Affectation(
        syncId: const Uuid().v4(),
        conducteurId: _conducteurSelectionne!.id!,
        vehiculeId: _vehiculeSelectionne!.id!,
        dateDebut: _dateDebut!.toIso8601String(),
      );

      await _affectationRepository.ajouterAffectation(affectation);

      if (!mounted) return;

      setState(() {
        _conducteurSelectionne = null;
        _vehiculeSelectionne = null;
        _dateDebut = DateTime.now();
        _enregistrement = false;
      });

      await chargerDonnees();
      if (!mounted) return;
      AppSnackBar.succes(context, 'Affectation enregistrée avec succès.');
    } catch (e) {
      if (!mounted) return;

      setState(() => _enregistrement = false);
      AppSnackBar.erreur(context, 'Erreur : $e');
    }
  }

  Future<void> terminerAffectation(Affectation affectation) async {
    final debut = DateTime.tryParse(affectation.dateDebut) ?? DateTime(2020);
    final initiale = DateTime.now().isBefore(debut) ? debut : DateTime.now();

    final dateFin = await showDatePicker(
      context: context,
      initialDate: initiale,
      firstDate: debut,
      lastDate: DateTime(2035),
      helpText: 'Choisir la date de fin',
    );

    if (dateFin == null) return;

    try {
      await _affectationRepository.terminerAffectation(
        affectation.id!,
        dateFin.toIso8601String(),
      );
      await chargerDonnees();
      if (!mounted) return;
      AppSnackBar.succes(context, 'Affectation terminée avec succès.');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Erreur : $e');
    }
  }

  Widget _construireFormulaire() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Nouvelle affectation',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Associer un conducteur à un véhicule disponible.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),

            DropdownButtonFormField<Conducteur>(
              key: ValueKey('cond-${_conducteurSelectionne?.id}'),
              initialValue: _conducteurSelectionne,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Choisir un conducteur',
                prefixIcon: Icon(Icons.person_outline),
              ),
              items: _conducteurs.map((conducteur) {
                return DropdownMenuItem<Conducteur>(
                  value: conducteur,
                  child: Text(
                    '${conducteur.prenom} ${conducteur.nom}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) =>
                  setState(() => _conducteurSelectionne = value),
            ),
            const SizedBox(height: AppSpacing.md),

            DropdownButtonFormField<Vehicule>(
              key: ValueKey('veh-${_vehiculeSelectionne?.id}'),
              initialValue: _vehiculeSelectionne,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Choisir un véhicule',
                prefixIcon: Icon(Icons.directions_car_outlined),
              ),
              items: _vehicules.map((vehicule) {
                return DropdownMenuItem<Vehicule>(
                  value: vehicule,
                  child: Text(
                    '${vehicule.immatriculation} - ${vehicule.marque} ${vehicule.modele}',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) =>
                  setState(() => _vehiculeSelectionne = value),
            ),
            const SizedBox(height: AppSpacing.md),

            OutlinedButton.icon(
              onPressed: choisirDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _dateDebut == null
                    ? 'Choisir la date de début'
                    : 'Début : ${_formaterDate(_dateDebut!)}',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            ElevatedButton.icon(
              onPressed: _enregistrement ? null : enregistrerAffectation,
              icon: _enregistrement
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _enregistrement
                    ? 'Enregistrement...'
                    : 'Enregistrer l’affectation',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carteAffectation(Affectation affectation) {
    final estActive = affectation.dateFin == null;
    final couleur = estActive ? AppColors.success : AppColors.textSecondary;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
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
                    Icons.assignment_ind_outlined,
                    color: couleur,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nomConducteur(affectation.conducteurId),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _libelleVehicule(affectation.vehiculeId),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    estActive
                        ? 'Depuis le ${_formaterDateIso(affectation.dateDebut)}'
                        : 'Du ${_formaterDateIso(affectation.dateDebut)} au ${_formaterDateIso(affectation.dateFin!)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: estActive ? 'Active' : 'Terminée',
                  couleur: couleur,
                ),
                SyncStatusBadge(statutSync: affectation.statutSync),
              ],
            ),
            if (estActive) ...[
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => terminerAffectation(affectation),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    foregroundColor: AppColors.warning,
                    side: BorderSide(
                      color: AppColors.warning.withValues(alpha: 0.5),
                    ),
                  ),
                  icon: const Icon(Icons.event_available_outlined, size: 18),
                  label: const Text('Terminer'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Affectations'),
        actions: [
          IconButton(
            onPressed: chargerDonnees,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: chargerDonnees,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (_conducteurs.isEmpty || _vehicules.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, color: AppColors.warning),
                            SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'Ajoutez au moins un conducteur et un véhicule avant de créer une affectation.',
                                style: TextStyle(color: AppColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    _construireFormulaire(),

                  const SizedBox(height: AppSpacing.xl),
                  AppSectionHeader(
                    titre: 'Historique (${_affectations.length})',
                  ),
                  const SizedBox(height: AppSpacing.md),

                  if (_affectations.isEmpty)
                    const AppEmptyState(
                      icone: Icons.assignment_ind_outlined,
                      titre: 'Aucune affectation enregistrée',
                      description: 'Créez une affectation ci-dessus pour suivre l’attribution des véhicules.',
                    )
                  else
                    ..._affectations.map(_carteAffectation),
                ],
              ),
            ),
    );
  }
}
