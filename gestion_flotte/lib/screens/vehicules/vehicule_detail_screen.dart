import 'package:material_ui/material_ui.dart';

import '../../models/affectation.dart';
import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../repositories/affectation_repository.dart';
import '../../repositories/bon_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/station_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_section_header.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_badge.dart';
import '../bons/bon_detail_screen.dart';

/// Page de détails d'un véhicule avec ses statistiques et l'historique de ses pleins.
class VehiculeDetailScreen extends StatefulWidget {
  final Vehicule vehicule;

  const VehiculeDetailScreen({super.key, required this.vehicule});

  @override
  State<VehiculeDetailScreen> createState() => _VehiculeDetailScreenState();
}

class _VehiculeDetailScreenState extends State<VehiculeDetailScreen> {
  final _bonRepository = BonRepository();
  final _stationRepository = StationRepository();
  final _conducteurRepository = ConducteurRepository();
  final _affectationRepository = AffectationRepository();

  bool _chargement = true;
  List<BonCarburant> _bons = [];
  List<Station> _stations = [];
  List<Conducteur> _conducteurs = [];
  List<Affectation> _affectations = [];

  static const Map<String, String> _libellesStatuts = {
    'cree': 'Créé',
    'en_attente_validation': 'En attente de validation',
    'valide': 'Validé',
    'rejete': 'Rejeté',
  };

  @override
  void initState() {
    super.initState();
    _chargerHistorique();
  }

  Future<void> _chargerHistorique() async {
    try {
      final resultats = await Future.wait([
        _bonRepository.filtrerBons(vehiculeId: widget.vehicule.id),
        _stationRepository.obtenirStations(inclureInactives: true),
        _conducteurRepository.obtenirConducteurs(),
        _affectationRepository.obtenirAffectationsParVehicule(
          widget.vehicule.id!,
        ),
      ]);

      if (!mounted) return;

      setState(() {
        _bons = resultats[0] as List<BonCarburant>;
        _stations = resultats[1] as List<Station>;
        _conducteurs = resultats[2] as List<Conducteur>;
        _affectations = resultats[3] as List<Affectation>;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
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

  Color _couleurStatutBon(String statut) {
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

  String _formaterDate(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(date.day)}/${d(date.month)}/${date.year}';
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

  Station? _trouverStation(int id) {
    final res = _stations.where((s) => s.id == id);
    return res.isEmpty ? null : res.first;
  }

  Conducteur? _trouverConducteur(int id) {
    final res = _conducteurs.where((c) => c.id == id);
    return res.isEmpty ? null : res.first;
  }

  double get _totalLitres => _bons.fold(0, (s, b) => s + b.litres);

  double get _totalDepenses => _bons.fold(0, (s, b) => s + b.montantTotal);

  double? get _consommationMoyenne {
    if (_bons.length < 2) return null;
    final tries = [..._bons]
      ..sort((a, b) => a.kilometrage.compareTo(b.kilometrage));
    final distance = tries.last.kilometrage - tries.first.kilometrage;
    if (distance <= 0) return null;
    double litresTrajet = 0;
    for (int i = 1; i < tries.length; i++) {
      litresTrajet += tries[i].litres;
    }
    return (litresTrajet / distance) * 100;
  }

  Widget _carteBon(BonCarburant bon) {
    final station = _trouverStation(bon.stationId);
    final conducteur = _trouverConducteur(bon.conducteurId);
    final couleur = _couleurStatutBon(bon.statut);
    final libelle = _libellesStatuts[bon.statut] ?? bon.statut;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BonDetailScreen(
              bon: bon,
              station: station,
              conducteur: conducteur,
              vehicule: widget.vehicule,
              libelleStatut: libelle,
              onModifier: () => AppSnackBar.info(
                context,
                'Ouvrez l’onglet Bons pour modifier ce bon.',
              ),
              onModifierStatut: () => AppSnackBar.info(
                context,
                'Ouvrez l’onglet Bons pour modifier le statut.',
              ),
              onSupprimer: () => AppSnackBar.info(
                context,
                'Ouvrez l’onglet Bons pour supprimer ce bon.',
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      bon.numeroBon == null || bon.numeroBon!.isEmpty
                          ? 'Bon #${bon.id}'
                          : bon.numeroBon!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    _formaterMontant(bon.montantTotal),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${_formaterDate(bon.dateHeure)} • ${station?.nom ?? 'Station inconnue'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${bon.litres.toStringAsFixed(2)} L • ${bon.kilometrage.toStringAsFixed(0)} km • ${conducteur == null ? 'Conducteur inconnu' : '${conducteur.prenom} ${conducteur.nom}'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 4,
                children: [
                  StatusBadge(label: libelle, couleur: couleur),
                  SyncStatusBadge(statutSync: bon.statutSync),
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
    final v = widget.vehicule;
    final conso = _consommationMoyenne;

    return Scaffold(
      appBar: AppBar(
        title: Text(v.immatriculation),
        actions: [
          IconButton(
            onPressed: _chargerHistorique,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _chargerHistorique,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // Fiche principale du véhicule
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.immatriculation,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${v.marque} ${v.modele} • ${v.type}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            StatusBadge(
                              label: v.etat,
                              couleur: _couleurEtat(v.etat),
                            ),
                            StatusBadge(
                              label: v.carburant,
                              couleur: Colors.white,
                            ),
                            StatusBadge(
                              label:
                                  '${v.capaciteReservoir.toStringAsFixed(0)} L',
                              couleur: Colors.white,
                            ),
                            StatusBadge(
                              label: '${v.kilometrage.toStringAsFixed(0)} km',
                              couleur: Colors.white,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Indicateurs réels du véhicule
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final largeur =
                          (constraints.maxWidth - AppSpacing.md) / 2;
                      return Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          SizedBox(
                            width: largeur,
                            child: StatCard(
                              titre: 'Pleins enregistrés',
                              valeur: '${_bons.length}',
                              icone: Icons.receipt_long_outlined,
                              couleur: AppColors.secondary,
                            ),
                          ),
                          SizedBox(
                            width: largeur,
                            child: StatCard(
                              titre: 'Litres consommés',
                              valeur: '${_totalLitres.toStringAsFixed(1)} L',
                              icone: Icons.local_gas_station_outlined,
                              couleur: AppColors.success,
                            ),
                          ),
                          SizedBox(
                            width: largeur,
                            child: StatCard(
                              titre: 'Dépenses totales',
                              valeur: _formaterMontant(_totalDepenses),
                              icone: Icons.payments_outlined,
                              couleur: AppColors.error,
                            ),
                          ),
                          SizedBox(
                            width: largeur,
                            child: StatCard(
                              titre: 'Conso. moyenne',
                              valeur: conso == null
                                  ? '—'
                                  : '${conso.toStringAsFixed(1)} L/100',
                              sousTitre: conso == null ? '≥ 2 pleins' : null,
                              icone: Icons.speed_outlined,
                              couleur: AppColors.warning,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Historique des pleins
                  AppSectionHeader(
                    titre: 'Historique des pleins (${_bons.length})',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_bons.isEmpty)
                    const AppEmptyState(
                      icone: Icons.receipt_long_outlined,
                      titre: 'Aucun plein enregistré',
                      description:
                          'Les bons liés à ce véhicule apparaîtront ici.',
                    )
                  else
                    ..._bons.map(_carteBon),

                  if (_affectations.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    AppSectionHeader(
                      titre: 'Affectations (${_affectations.length})',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ..._affectations.map((a) {
                      final cond = _trouverConducteur(a.conducteurId);
                      final estActive = a.dateFin == null;
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          leading: Icon(
                            Icons.person_outline,
                            color: estActive
                                ? AppColors.success
                                : AppColors.textSecondary,
                          ),
                          title: Text(
                            cond == null
                                ? 'Conducteur inconnu'
                                : '${cond.prenom} ${cond.nom}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            estActive
                                ? 'Depuis le ${_formaterDate(a.dateDebut)}'
                                : 'Du ${_formaterDate(a.dateDebut)} au ${_formaterDate(a.dateFin!)}',
                          ),
                          trailing: StatusBadge(
                            label: estActive ? 'Active' : 'Terminée',
                            couleur: estActive
                                ? AppColors.success
                                : AppColors.textSecondary,
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
    );
  }
}
