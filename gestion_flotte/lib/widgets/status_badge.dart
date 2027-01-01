import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Badge color├® en pilule pour afficher un statut (v├®hicule, station, bon, affectation).
class StatusBadge extends StatelessWidget {
  final String label;
  final Color couleur;
  final IconData? icone;

  const StatusBadge({
    super.key,
    required this.label,
    required this.couleur,
    this.icone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: couleur),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge sp├®cifique pour l'├®tat de synchronisation Firebase.
class SyncStatusBadge extends StatelessWidget {
  final String statutSync;

  const SyncStatusBadge({super.key, required this.statutSync});

  @override
  Widget build(BuildContext context) {
    final estSynchronise = statutSync == 'synchronise';
    return StatusBadge(
      label: estSynchronise ? 'Synchronis├®' : 'En attente',
      couleur: estSynchronise ? AppColors.success : AppColors.warning,
      icone: estSynchronise
          ? Icons.cloud_done_outlined
          : Icons.cloud_upload_outlined,
    );
  }
}
