import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Bandeau visuel de statut de synchronisation — visible sur les écrans
/// de saisie terrain pour indiquer que les actions fonctionnent hors ligne.
class SyncBanner extends StatelessWidget {
  final SyncStatus status;

  const SyncBanner({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, icon, label) = switch (status) {
      SyncStatus.offline => (
          AppColors.offline,
          Icons.cloud_off_rounded,
          'Hors ligne — les données seront synchronisées au retour du réseau'
        ),
      SyncStatus.syncing => (
          AppColors.syncing,
          Icons.sync_rounded,
          'Synchronisation en cours…'
        ),
      SyncStatus.synced => (
          AppColors.synced,
          Icons.cloud_done_rounded,
          'Toutes les données sont synchronisées'
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: color.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
