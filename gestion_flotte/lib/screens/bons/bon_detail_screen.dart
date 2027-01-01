import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/bon_carburant.dart';
import '../../models/conducteur.dart';
import '../../models/station.dart';
import '../../models/vehicule.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_badge.dart';

class BonDetailScreen extends StatelessWidget {
  final BonCarburant bon;
  final Station? station;
  final Conducteur? conducteur;
  final Vehicule? vehicule;
  final String libelleStatut;
  final bool lectureSeule;
  final VoidCallback onModifier;
  final VoidCallback onModifierStatut;
  final VoidCallback onSupprimer;
  final VoidCallback? onValider;
  final VoidCallback? onRejeter;

  const BonDetailScreen({
    super.key,
    required this.bon,
    required this.station,
    required this.conducteur,
    required this.vehicule,
    required this.libelleStatut,
    this.lectureSeule = false,
    required this.onModifier,
    required this.onModifierStatut,
    required this.onSupprimer,
    this.onValider,
    this.onRejeter,
  });

  String _formaterDateHeure(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;

    String d(int n) => n.toString().padLeft(2, '0');

    return '${d(date.day)}/${d(date.month)}/${date.year} '
        'à ${d(date.hour)}:${d(date.minute)}';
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

  Widget _ligneInfo(IconData icone, String libelle, String valeur) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 19, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  libelle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valeur,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final couleurStatut = _couleurStatut(bon.statut);
    final fichierImage =
        bon.cheminImage != null && bon.cheminImage!.trim().isNotEmpty
        ? File(bon.cheminImage!)
        : null;
    final aImageLocale = fichierImage != null && fichierImage.existsSync();
    final imageUrl = bon.imageUrl?.trim();
    final aImageDistante =
        !aImageLocale && imageUrl != null && imageUrl.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          bon.numeroBon == null || bon.numeroBon!.isEmpty
              ? 'Bon #${bon.id}'
              : 'Bon ${bon.numeroBon}',
        ),
        actions: lectureSeule
            ? null
            : [
                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onModifier();
                  },
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Modifier le bon',
                ),
                IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onSupprimer();
                  },
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Supprimer le bon',
                ),
              ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // En-tête montant + badges
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Montant total',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _formaterMontant(bon.montantTotal),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${bon.litres.toStringAsFixed(2)} L • ${bon.typeCarburant} • '
                  '${bon.prixUnitaire.toStringAsFixed(0)} FCFA/L',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusBadge(
                label: libelleStatut,
                couleur: couleurStatut,
                icone: Icons.flag_outlined,
              ),
              SyncStatusBadge(statutSync: bon.statutSync),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          if (aImageLocale || aImageDistante) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    child: Text(
                      'Photo du ticket',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  aImageLocale
                      ? Image.file(
                          fichierImage,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox(
                                height: 160,
                                child: Center(
                                  child: Text('Photo indisponible.'),
                                ),
                              ),
                        )
                      : Image.network(
                          imageUrl!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(
                              height: 220,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox(
                                height: 160,
                                child: Center(
                                  child: Text('Photo indisponible.'),
                                ),
                              ),
                        ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // Informations détaillées
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Détails du ravitaillement',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(),
                  const SizedBox(height: AppSpacing.xs),
                  _ligneInfo(
                    Icons.confirmation_number_outlined,
                    'Numéro du bon',
                    bon.numeroBon == null || bon.numeroBon!.isEmpty
                        ? 'Non renseigné'
                        : bon.numeroBon!,
                  ),
                  _ligneInfo(
                    Icons.calendar_month_outlined,
                    'Date et heure',
                    _formaterDateHeure(bon.dateHeure),
                  ),
                  _ligneInfo(
                    Icons.local_gas_station_outlined,
                    'Station-service',
                    station == null
                        ? 'Station inconnue'
                        : [
                            station!.nom,
                            if (station!.localisation != null)
                              station!.localisation!,
                            if (station!.adresse != null) station!.adresse!,
                          ].join(' • '),
                  ),
                  _ligneInfo(
                    Icons.person_outline,
                    'Conducteur',
                    conducteur == null
                        ? 'Conducteur inconnu'
                        : '${conducteur!.prenom} ${conducteur!.nom}',
                  ),
                  _ligneInfo(
                    Icons.directions_car_outlined,
                    'Véhicule',
                    vehicule == null
                        ? 'Véhicule inconnu'
                        : '${vehicule!.type} ${vehicule!.marque} ${vehicule!.modele} (${vehicule!.immatriculation})',
                  ),
                  _ligneInfo(
                    Icons.speed_outlined,
                    'Kilométrage',
                    '${bon.kilometrage.toStringAsFixed(0)} km',
                  ),
                ],
              ),
            ),
          ),

          if (!lectureSeule) ...[
            const SizedBox(height: AppSpacing.xl),
            if (bon.statut == 'cree' ||
                bon.statut == 'en_attente_validation') ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onValider == null
                          ? null
                          : () {
                              Navigator.pop(context);
                              onValider!();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Valider'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRejeter == null
                          ? null
                          : () {
                              Navigator.pop(context);
                              onRejeter!();
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Rejeter'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onModifierStatut();
              },
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Modifier le statut'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                onModifier();
              },
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Modifier les informations'),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      ),
    );
  }
}
