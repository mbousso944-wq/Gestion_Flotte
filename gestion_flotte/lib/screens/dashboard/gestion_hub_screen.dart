import 'package:material_ui/material_ui.dart';

import '../../repositories/affectation_repository.dart';
import '../../repositories/conducteur_repository.dart';
import '../../repositories/station_repository.dart';
import '../../theme/app_theme.dart';
import '../affectations/affectation_screen.dart';
import '../conducteurs/conducteur_screen.dart';
import '../stations/station_screen.dart';

/// Hub de navigation regroupant Conducteurs, Stations et Affectations.
class GestionHubScreen extends StatefulWidget {
  const GestionHubScreen({super.key});

  @override
  State<GestionHubScreen> createState() => GestionHubScreenState();
}

class GestionHubScreenState extends State<GestionHubScreen> {
  final _conducteurRepository = ConducteurRepository();
  final _stationRepository = StationRepository();
  final _affectationRepository = AffectationRepository();

  int _nbConducteurs = 0;
  int _nbStations = 0;
  int _nbAffectationsActives = 0;
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    chargerCompteurs();
  }

  Future<void> chargerCompteurs() async {
    try {
      final conducteurs = await _conducteurRepository.obtenirConducteurs();
      final stations = await _stationRepository.obtenirStations();
      final affectations = await _affectationRepository.obtenirAffectations();

      if (!mounted) return;
      setState(() {
        _nbConducteurs = conducteurs.length;
        _nbStations = stations.length;
        _nbAffectationsActives = affectations
            .where((a) => a.dateFin == null)
            .length;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _chargement = false);
    }
  }

  Future<void> _ouvrir(Widget ecran) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ecran),
    );
    await chargerCompteurs();
  }

  Widget _carteModule({
    required IconData icone,
    required String titre,
    required String sousTitre,
    required String compteur,
    required Color couleur,
    required VoidCallback onTap,
  }) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: couleur.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icone, color: couleur, size: 28),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sousTitre,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      compteur,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: couleur,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestion')),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: chargerCompteurs,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  const Text(
                    'Modules de la flotte',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _carteModule(
                    icone: Icons.people_outline,
                    titre: 'Conducteurs',
                    sousTitre: 'Ajouter, modifier et consulter les profils.',
                    compteur: '$_nbConducteurs conducteur(s) enregistré(s)',
                    couleur: AppColors.primary,
                    onTap: () => _ouvrir(const ConducteurScreen()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _carteModule(
                    icone: Icons.local_gas_station_outlined,
                    titre: 'Stations-service',
                    sousTitre: 'Gérer les stations partenaires et leur état.',
                    compteur: '$_nbStations station(s) enregistrée(s)',
                    couleur: AppColors.success,
                    onTap: () => _ouvrir(const StationScreen()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _carteModule(
                    icone: Icons.assignment_ind_outlined,
                    titre: 'Affectations',
                    sousTitre:
                        'Associer conducteurs et véhicules, voir l’historique.',
                    compteur:
                        '$_nbAffectationsActives affectation(s) active(s)',
                    couleur: AppColors.secondary,
                    onTap: () => _ouvrir(const AffectationScreen()),
                  ),
                ],
              ),
            ),
    );
  }
}
