import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../database/database_helper.dart';
import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../repositories/bon_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/station_repository.dart';
import '../../repositories/vehicule_repository.dart';
import '../../services/synchronisation_automatique_service.dart';
import '../../services/synchronisation_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_section_header.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/stat_card.dart';
import '../affectations/affectation_screen.dart';
import '../conducteurs/conducteur_screen.dart';
import '../stations/station_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onAllerVersOnglet;

  const DashboardScreen({super.key, required this.onAllerVersOnglet});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  late final StreamSubscription<void> _abonnementSynchronisation;

  final _vehiculeRepository = VehiculeRepository();
  final _conducteurRepository = ConducteurRepository();
  final _stationRepository = StationRepository();
  final _bonRepository = BonRepository();

  bool _chargement = true;
  bool _synchronisationEnCours = false;

  int _nbVehicules = 0;
  int _nbVehiculesActifs = 0;
  int _nbConducteurs = 0;
  int _nbStations = 0;
  int _nbStationsActives = 0;
  int _nbBons = 0;
  int _nbBonsValides = 0;
  int _nbBonsEnAttente = 0;
  int _elementsEnAttenteSync = 0;

  double _totalLitres = 0;
  double _depensesTotales = 0;
  double _depensesMois = 0;
  double? _consoMoyenne;

  @override
  void initState() {
    super.initState();
    _abonnementSynchronisation = SynchronisationAutomatiqueService
        .instance
        .synchronisationsTerminees
        .listen((_) {
          if (mounted) unawaited(chargerStatistiques());
        });
    chargerStatistiques();
  }

  @override
  void dispose() {
    unawaited(_abonnementSynchronisation.cancel());
    super.dispose();
  }

  Future<void> chargerStatistiques() async {
    try {
      final resultats = await Future.wait([
        _vehiculeRepository.obtenirVehicules(),
        _conducteurRepository.obtenirConducteurs(),
        _stationRepository.obtenirStations(inclureInactives: true),
        _bonRepository.obtenirBons(),
        _compterElementsASynchroniser(),
      ]);

      final vehicules = resultats[0] as List<Vehicule>;
      final conducteurs = resultats[1] as List<Conducteur>;
      final stations = resultats[2] as List<Station>;
      final bons = resultats[3] as List<BonCarburant>;
      final enAttenteSync = resultats[4] as int;

      final maintenant = DateTime.now();
      double litres = 0;
      double depenses = 0;
      double depensesMois = 0;
      int bonsValides = 0;
      int bonsEnAttente = 0;

      // Regroupement par véhicule pour estimer la consommation moyenne (L/100 km)
      final bonsParVehicule = <int, List<BonCarburant>>{};

      for (final bon in bons) {
        litres += bon.litres;
        depenses += bon.montantTotal;

        final date = DateTime.tryParse(bon.dateHeure);
        if (date != null &&
            date.year == maintenant.year &&
            date.month == maintenant.month) {
          depensesMois += bon.montantTotal;
        }

        if (bon.statut == 'valide') bonsValides++;
        if (bon.statut == 'en_attente_validation' || bon.statut == 'cree') {
          bonsEnAttente++;
        }

        bonsParVehicule.putIfAbsent(bon.vehiculeId, () => []).add(bon);
      }

      // Calcul réel de consommation moyenne (L/100 km) sur les véhicules ayant ≥ 2 pleins
      double sommeConso = 0;
      int nbVehiculesCalculables = 0;
      for (final liste in bonsParVehicule.values) {
        if (liste.length < 2) continue;
        liste.sort((a, b) => a.kilometrage.compareTo(b.kilometrage));
        final distance = liste.last.kilometrage - liste.first.kilometrage;
        if (distance <= 0) continue;
        double litresTrajet = 0;
        for (int i = 1; i < liste.length; i++) {
          litresTrajet += liste[i].litres;
        }
        sommeConso += (litresTrajet / distance) * 100;
        nbVehiculesCalculables++;
      }

      if (!mounted) return;

      setState(() {
        _nbVehicules = vehicules.length;
        _nbVehiculesActifs = vehicules
            .where((v) => v.etat == 'Actif' || v.etat == 'Disponible')
            .length;
        _nbConducteurs = conducteurs.length;
        _nbStations = stations.length;
        _nbStationsActives = stations.where((s) => s.active).length;
        _nbBons = bons.length;
        _nbBonsValides = bonsValides;
        _nbBonsEnAttente = bonsEnAttente;
        _totalLitres = litres;
        _depensesTotales = depenses;
        _depensesMois = depensesMois;
        _consoMoyenne = nbVehiculesCalculables > 0
            ? sommeConso / nbVehiculesCalculables
            : null;
        _elementsEnAttenteSync = enAttenteSync;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _chargement = false);
      AppSnackBar.erreur(
        context,
        'Erreur de chargement du tableau de bord : $e',
      );
    }
  }

  Future<int> _compterElementsASynchroniser() async {
    final db = await DatabaseHelper.instance.database;
    const tables = [
      'stations',
      'vehicules',
      'conducteurs',
      'affectations',
      'bons_carburant',
    ];
    int total = 0;
    for (final table in tables) {
      final res = await db.rawQuery(
        "SELECT COUNT(*) as total FROM $table WHERE statut_sync = 'a_synchroniser'",
      );
      total += (res.first['total'] as int?) ?? 0;
    }
    return total;
  }

  Future<void> _synchroniserTout() async {
    setState(() => _synchronisationEnCours = true);
    try {
      final resultats = await SynchronisationService.instance
          .synchroniserTout();
      await chargerStatistiques();

      if (!mounted) return;

      final totalEnvoye = resultats.values.fold<int>(0, (a, b) => a + b);
      AppSnackBar.succes(
        context,
        totalEnvoye == 0
            ? 'Toutes les données sont déjà synchronisées.'
            : '$totalEnvoye élément(s) synchronisé(s) avec Firebase.',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Échec de synchronisation : $e');
    } finally {
      if (mounted) {
        setState(() => _synchronisationEnCours = false);
      }
    }
  }

  String _formaterMontant(double montant) {
    final entier = montant.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < entier.length; i++) {
      final positionInverse = entier.length - i;
      buffer.write(entier[i]);
      if (positionInverse > 1 && positionInverse % 3 == 1) {
        buffer.write(' ');
      }
    }
    return '$buffer FCFA';
  }

  String _nomAfficheUtilisateur() {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }
    final email = user?.email ?? '';
    if (email.contains('@')) {
      return email.split('@').first;
    }
    return 'Gestionnaire';
  }

  Future<void> _deconnecter() async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Déconnecter'),
          ),
        ],
      ),
    );

    if (confirmation == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _ouvrirEcran(Widget ecran) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ecran),
    );
    await chargerStatistiques();
  }

  Widget _construireBanniereSync() {
    final estAJour = _elementsEnAttenteSync == 0;
    final couleur = estAJour ? AppColors.success : AppColors.warning;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: couleur.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                estAJour
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_sync_outlined,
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
                    estAJour
                        ? 'Synchronisation à jour'
                        : '$_elementsEnAttenteSync élément(s) en attente',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    estAJour
                        ? 'Toutes vos données SQLite sont envoyées.'
                        : 'Enregistrez-les sur Firebase dès que possible.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filledTonal(
              onPressed: _synchronisationEnCours ? null : _synchroniserTout,
              tooltip: 'Synchroniser maintenant',
              icon: _synchronisationEnCours
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tuileAccesRapide({
    required IconData icone,
    required String titre,
    required Color couleur,
    required VoidCallback onTap,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icone, color: couleur, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  titre,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tableau de bord'),
        actions: [
          IconButton(
            onPressed: chargerStatistiques,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
          IconButton(
            onPressed: _deconnecter,
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: chargerStatistiques,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // En-tête de bienvenue
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, Color(0xFF1E3A5F)],
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.16),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour, ${_nomAfficheUtilisateur()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        const Text(
                          'Vue d’ensemble réelle de votre flotte et de vos pleins.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Dépenses du mois',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formaterMontant(_depensesMois),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: Colors.white24,
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Volume total',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_totalLitres.toStringAsFixed(1)} L',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Indicateur de synchronisation Firebase
                  _construireBanniereSync(),

                  const SizedBox(height: AppSpacing.xl),

                  // Statistiques clés
                  const AppSectionHeader(titre: 'Indicateurs clés'),
                  const SizedBox(height: AppSpacing.md),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final colonnes = constraints.maxWidth >= 600 ? 3 : 2;
                      final largeurCarte =
                          (constraints.maxWidth -
                              (AppSpacing.md * (colonnes - 1))) /
                          colonnes;

                      return Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Véhicules',
                              valeur: '$_nbVehicules',
                              sousTitre: '$_nbVehiculesActifs actif(s)',
                              icone: Icons.directions_car_outlined,
                              couleur: AppColors.secondary,
                              onTap: () => widget.onAllerVersOnglet(2),
                            ),
                          ),
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Conducteurs',
                              valeur: '$_nbConducteurs',
                              icone: Icons.people_outline,
                              couleur: AppColors.primary,
                              onTap: () =>
                                  _ouvrirEcran(const ConducteurScreen()),
                            ),
                          ),
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Stations',
                              valeur: '$_nbStations',
                              sousTitre: '$_nbStationsActives active(s)',
                              icone: Icons.local_gas_station_outlined,
                              couleur: AppColors.success,
                              onTap: () => _ouvrirEcran(const StationScreen()),
                            ),
                          ),
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Bons carburant',
                              valeur: '$_nbBons',
                              sousTitre:
                                  '$_nbBonsValides validé(s) • $_nbBonsEnAttente en cours',
                              icone: Icons.receipt_long_outlined,
                              couleur: AppColors.warning,
                              onTap: () => widget.onAllerVersOnglet(1),
                            ),
                          ),
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Dépenses totales',
                              valeur: _formaterMontant(_depensesTotales),
                              icone: Icons.payments_outlined,
                              couleur: AppColors.error,
                            ),
                          ),
                          SizedBox(
                            width: largeurCarte,
                            child: StatCard(
                              titre: 'Conso. moyenne',
                              valeur: _consoMoyenne == null
                                  ? '—'
                                  : '${_consoMoyenne!.toStringAsFixed(1)} L/100',
                              sousTitre: _consoMoyenne == null
                                  ? '≥ 2 pleins requis'
                                  : 'Estimation réelle',
                              icone: Icons.speed_outlined,
                              couleur: AppColors.secondary,
                            ),
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Accès rapides
                  const AppSectionHeader(titre: 'Accès rapides'),
                  const SizedBox(height: AppSpacing.md),

                  _tuileAccesRapide(
                    icone: Icons.receipt_long_outlined,
                    titre: 'Bons de carburant',
                    couleur: AppColors.secondary,
                    onTap: () => widget.onAllerVersOnglet(1),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _tuileAccesRapide(
                    icone: Icons.assignment_ind_outlined,
                    titre: 'Affectations conducteur / véhicule',
                    couleur: AppColors.primary,
                    onTap: () => _ouvrirEcran(const AffectationScreen()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _tuileAccesRapide(
                    icone: Icons.people_outline,
                    titre: 'Gérer les conducteurs',
                    couleur: AppColors.success,
                    onTap: () => _ouvrirEcran(const ConducteurScreen()),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _tuileAccesRapide(
                    icone: Icons.local_gas_station_outlined,
                    titre: 'Gérer les stations-service',
                    couleur: AppColors.warning,
                    onTap: () => _ouvrirEcran(const StationScreen()),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
    );
  }
}
