import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Helpers centralis├®s pour afficher des notifications coh├®rentes.
class AppSnackBar {
  AppSnackBar._();

  static void succes(BuildContext context, String message) {
    _afficher(context, message, AppColors.success, Icons.check_circle_outline);
  }

  static void erreur(BuildContext context, String message) {
    _afficher(context, message, AppColors.error, Icons.error_outline);
  }

  static void avertissement(BuildContext context, String message) {
    _afficher(context, message, AppColors.warning, Icons.warning_amber_rounded);
  }

  static void info(BuildContext context, String message) {
    _afficher(context, message, AppColors.primary, Icons.info_outline);
  }

  static void _afficher(
    BuildContext context,
    String message,
    Color couleur,
    IconData icone,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: couleur,
          content: Row(
            children: [
              Icon(icone, color: Colors.white, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
