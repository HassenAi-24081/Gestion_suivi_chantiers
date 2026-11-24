import 'package:flutter/material.dart';
import '../data/sync_service.dart';
import '../theme/app_theme.dart';

/// Bandeau visuel de statut de synchronisation — visible sur les écrans
/// de saisie terrain pour indiquer que les actions fonctionnent hors ligne.
///
/// Purement présentationnel : [status] pilote la couleur/icône/texte,
/// [detail] permet d'afficher une ligne secondaire (ex. progression
/// "3 / 5 éléments synchronisés" ou l'heure de dernière synchro). Pour un
/// bandeau qui se met à jour tout seul en fonction de l'état réel de
/// [SyncService], utiliser [LiveSyncBanner] plutôt que ce widget directement.
class SyncBanner extends StatelessWidget {
  final SyncStatus status;
  final String? detail;
  final VoidCallback? onTap;

  const SyncBanner({super.key, required this.status, this.detail, this.onTap});

  String get _libelle {
    switch (status) {
      case SyncStatus.offline:
        return 'Hors ligne — vos modifications sont enregistrées localement et seront synchronisées au retour du réseau';
      case SyncStatus.syncing:
        return 'Synchronisation en cours…';
      case SyncStatus.synced:
        return 'Toutes les données sont synchronisées';
      case SyncStatus.error:
        return 'Échec de synchronisation — nouvelle tentative automatique';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = status.color;
    final content = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: color.withValues(alpha: 0.12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(status.icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _libelle,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: TextStyle(color: color.withValues(alpha: 0.85), fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

/// Bandeau qui se reconstruit automatiquement à partir de l'état global
/// exposé par [SyncService] (connectivité, file d'attente, dernière synchro).
/// À poser une fois par écran principal (accueil, saisie terrain…) — voir
/// AccueilScreen et RapportJournalierScreen.
class LiveSyncBanner extends StatelessWidget {
  final VoidCallback? onTap;

  const LiveSyncBanner({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SyncEtat>(
      valueListenable: SyncService.instance.etat,
      builder: (context, etat, _) {
        return SyncBanner(
          status: etat.status,
          detail: etat.libelleDetail,
          onTap: onTap,
        );
      },
    );
  }
}
