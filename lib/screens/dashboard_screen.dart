import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../logic/regles_metier.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/s_curve_chart.dart';
import 'chantier_detail_screen.dart';
import 'alertes_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final chantiers = MockData.chantiers;
    final fmt = NumberFormat.compactCurrency(locale: 'fr_FR', symbol: 'MRU');
    final avancementMoyen =
        chantiers.map((c) => ReglesMetier.avancementReelChantier(c.id)).reduce((a, b) => a + b) / chantiers.length;
    final budgetPrevuTotal = chantiers.map((c) => c.budget).reduce((a, b) => a + b);
    final budgetRealiseTotal =
        chantiers.map((c) => ReglesMetier.budgetRealiseChantier(c.id)).reduce((a, b) => a + b);
    final alertesActives = chantiers.where((c) => ReglesMetier.indicateurSante(c) != Indicateur.ok).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'Avancement global',
                '${avancementMoyen.toStringAsFixed(0)}%',
                Icons.trending_up_rounded,
                AppColors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                'Budget consommé',
                fmt.format(budgetRealiseTotal),
                Icons.account_balance_wallet_outlined,
                AppColors.navy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'Chantiers actifs',
                '${chantiers.length}',
                Icons.apartment_outlined,
                AppColors.navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kpiCard(
                'Alertes actives',
                '$alertesActives',
                Icons.notifications_active_outlined,
                AppColors.statusDanger,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AlertesScreen()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Avancement global — planifié vs réel', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _legendDot(AppColors.textSecondary, 'Planifié', dashed: true),
                    const SizedBox(width: 16),
                    _legendDot(AppColors.orange, 'Réel'),
                  ],
                ),
                const SizedBox(height: 12),
                SCurveChart(
                  planifie: MockData.courbePlanifiee('global'),
                  reel: MockData.courbeReelle('global'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Vue multi-chantiers', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            Text('Budget prévu total : ${fmt.format(budgetPrevuTotal)}',
                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 12),
        ...chantiers.map((c) {
          final avancementReel = ReglesMetier.avancementReelChantier(c.id);
          final avancementTheorique = ReglesMetier.avancementTheoriqueChantier(c.id);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ChantierDetailScreen(chantierId: c.id)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    StatusBadge(indicateur: ReglesMetier.indicateurSante(c), compact: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.nom, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text(
                            '${avancementReel.toStringAsFixed(0)}% réel · ${avancementTheorique.toStringAsFixed(0)}% théorique',
                            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 20),
                  if (onTap != null)
                    const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.textSecondary),
                ],
              ),
              const SizedBox(height: 10),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label, {bool dashed = false}) {
    return Row(
      children: [
        Container(width: 14, height: 2, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
