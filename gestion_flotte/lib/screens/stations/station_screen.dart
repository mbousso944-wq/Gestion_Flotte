import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../models/station.dart';
import '../../repositories/station_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/status_badge.dart';

class StationScreen extends StatefulWidget {
  const StationScreen({super.key});

  @override
  State<StationScreen> createState() => _StationScreenState();
}

class _StationScreenState extends State<StationScreen> {
  final StationRepository _repository = StationRepository();

  List<Station> _stations = [];
  bool _chargement = true;

  @override
  void initState() {
    super.initState();
    chargerStations();
  }

  Future<void> chargerStations() async {
    try {
      final resultat = await _repository.obtenirStations();

      if (!mounted) return;

      setState(() {
        _stations = resultat;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _chargement = false);
      AppSnackBar.erreur(context, 'Erreur de chargement : $e');
    }
  }

  Future<void> ouvrirFormulaire({Station? station}) async {
    final formulaireKey = GlobalKey<FormState>();

    final nomController = TextEditingController(text: station?.nom ?? '');
    final adresseController = TextEditingController(
      text: station?.adresse ?? '',
    );
    final localisationController = TextEditingController(
      text: station?.localisation ?? '',
    );
    final contactController = TextEditingController(
      text: station?.contact ?? '',
    );

    final resultat = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            station == null ? 'Ajouter une station' : 'Modifier la station',
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: formulaireKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nomController,
                      decoration: const InputDecoration(
                        labelText: 'Nom de la station',
                        prefixIcon: Icon(Icons.local_gas_station_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Veuillez saisir le nom.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: adresseController,
                      decoration: const InputDecoration(
                        labelText: 'Adresse',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: localisationController,
                      decoration: const InputDecoration(
                        labelText: 'Ville / Localisation',
                        prefixIcon: Icon(Icons.map_outlined),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact téléphonique',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formulaireKey.currentState!.validate()) return;

                try {
                  final nouvelleStation = Station(
                    id: station?.id,
                    syncId: station?.syncId ?? const Uuid().v4(),
                    nom: nomController.text.trim(),
                    adresse: adresseController.text.trim().isEmpty
                        ? null
                        : adresseController.text.trim(),
                    localisation: localisationController.text.trim().isEmpty
                        ? null
                        : localisationController.text.trim(),
                    contact: contactController.text.trim().isEmpty
                        ? null
                        : contactController.text.trim(),
                    active: station?.active ?? true,
                  );

                  if (station == null) {
                    await _repository.ajouterStation(nouvelleStation);
                  } else {
                    await _repository.modifierStation(nouvelleStation);
                  }

                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext, true);
                } catch (e) {
                  if (!dialogContext.mounted) return;
                  AppSnackBar.erreur(dialogContext, 'Erreur : $e');
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    nomController.dispose();
    adresseController.dispose();
    localisationController.dispose();
    contactController.dispose();

    if (resultat == true && mounted) {
      await chargerStations();
      if (!mounted) return;
      AppSnackBar.succes(
        context,
        station == null
            ? 'Station ajoutée avec succès.'
            : 'Station modifiée avec succès.',
      );
    }
  }

  Future<void> changerStatut(Station station) async {
    try {
      if (station.active) {
        await _repository.desactiverStation(station.id!);
      } else {
        await _repository.reactiverStation(station.id!);
      }

      await chargerStations();

      if (!mounted) return;

      AppSnackBar.succes(
        context,
        station.active
            ? 'Station désactivée avec succès.'
            : 'Station réactivée avec succès.',
      );
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erreur(context, 'Erreur : $e');
    }
  }

  Widget _ligneInfo(IconData icone, String texte) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icone, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texte,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _carteStation(Station station) {
    final couleur = station.active ? AppColors.success : AppColors.error;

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
                    Icons.local_gas_station_outlined,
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
                        station.nom,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: 4,
                        children: [
                          StatusBadge(
                            label: station.active ? 'Active' : 'Inactive',
                            couleur: couleur,
                          ),
                          SyncStatusBadge(statutSync: station.statutSync),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => ouvrirFormulaire(station: station),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  color: AppColors.secondary,
                  tooltip: 'Modifier',
                ),
              ],
            ),
            if (station.adresse != null ||
                station.localisation != null ||
                station.contact != null) ...[
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              if (station.adresse != null)
                _ligneInfo(Icons.location_on_outlined, station.adresse!),
              if (station.localisation != null)
                _ligneInfo(Icons.map_outlined, station.localisation!),
              if (station.contact != null)
                _ligneInfo(Icons.phone_outlined, station.contact!),
            ],
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => changerStatut(station),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  foregroundColor: station.active
                      ? AppColors.warning
                      : AppColors.success,
                  side: BorderSide(
                    color:
                        (station.active ? AppColors.warning : AppColors.success)
                            .withValues(alpha: 0.4),
                  ),
                ),
                icon: Icon(
                  station.active
                      ? Icons.pause_circle_outline
                      : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(station.active ? 'Désactiver' : 'Réactiver'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stations-service'),
        actions: [
          IconButton(
            onPressed: chargerStations,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _stations.isEmpty
          ? AppEmptyState(
              icone: Icons.local_gas_station_outlined,
              titre: 'Aucune station enregistrée',
              description: 'Ajoutez une station partenaire pour commencer.',
              actionLabel: 'Ajouter une station',
              onAction: () => ouvrirFormulaire(),
            )
          : RefreshIndicator(
              onRefresh: chargerStations,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  88,
                ),
                itemCount: _stations.length,
                itemBuilder: (context, index) =>
                    _carteStation(_stations[index]),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ouvrirFormulaire(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}
