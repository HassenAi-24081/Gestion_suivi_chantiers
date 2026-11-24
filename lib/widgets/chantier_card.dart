import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/chantier.dart';
import '../theme/app_theme.dart';
import 'app_progress_bar.dart';
import 'status_badge.dart';

/// Chantier summary card — layout ported from the reference design's
/// `ProjectCard` (name + location/status row, progress bar + percentage,
/// budget/due-date footer). Health indicator and real progress are
/// computed server-side (ChantierService, §12.1-12.3) and passed in by the
/// parent screen, which fetches them once for the whole list rather than
/// per-card. While not yet loaded, the card shows a neutral state.
class ChantierCard extends StatelessWidget {
  final Chantier chantier;
  final Indicateur? indicateur;
  final double? avancement;
  final VoidCallback onTap;

  const ChantierCard({
    super.key,
    required this.chantier,
    required this.onTap,
    this.indicateur,
    this.avancement,
  });

  @override
  Widget build(BuildContext context) {
    final indicateurAffiche = indicateur ?? Indicateur.ok;
    final avancementAffiche = (avancement ?? 0).round();
    final chargement = indicateur == null;
    final fmt = NumberFormat.currency(locale: 'fr_FR', symbol: 'MRU', decimalDigits: 0);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(16),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        chantier.nom,
                        style: AppTheme.display(fontSize: 17, color: AppColors.cardForeground, height: 1.1),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(LucideIcons.mapPin, size: 14, color: AppColors.mutedForeground),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${chantier.adresse} · ${chantier.statut.label}',
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.sans(fontSize: 13, color: AppColors.mutedForeground),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                chargement
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : StatusBadge(indicateur: indicateurAffiche),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppProgressBar(
                    value: avancementAffiche,
                    barColor: indicateurAffiche.color,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$avancementAffiche%',
                  style: AppTheme.display(fontSize: 14, color: AppColors.cardForeground),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(LucideIcons.wallet, size: 16, color: AppColors.mutedForeground),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fmt.format(chantier.budget),
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.sans(fontSize: 13, color: AppColors.mutedForeground),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(LucideIcons.calendarDays, size: 16, color: AppColors.mutedForeground),
                const SizedBox(width: 6),
                Text(
                  DateFormat('dd/MM/yyyy', 'fr_FR').format(chantier.dateFin),
                  style: AppTheme.sans(fontSize: 13, color: AppColors.mutedForeground),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
