import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../logic/regles_metier.dart';
import '../models/depense.dart';
import '../theme/app_theme.dart';

class BudgetScreen extends StatelessWidget {
  final String chantierId;
  final bool embedded;

  const BudgetScreen({super.key, required this.chantierId, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final chantier = MockData.chantierById(chantierId);
    final repartition = MockData.repartitionParCategorie(chantierId);
    final fmt = NumberFormat.currency(locale: 'fr_FR', symbol: 'MRU', decimalDigits: 0);

    final budgetRealise = ReglesMetier.budgetRealiseChantier(chantierId);
    final ecart = budgetRealise - chantier.budget;
    final tauxConsommation = ReglesMetier.tauxConsommationBudget(chantier);
    final seuilDepasse = tauxConsommation > chantier.seuilAlerteBudget;

    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (seuilDepasse)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.statusDanger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.statusDanger.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.statusDanger),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Seuil d\'alerte budgétaire dépassé (>${(chantier.seuilAlerteBudget * 100).toStringAsFixed(0)}% du budget prévu consommé).',
                    style: const TextStyle(color: AppColors.statusDanger, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Prévu vs réalisé', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  'Le réalisé ne compte que les dépenses validées.',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                _budgetBar('Budget prévu', chantier.budget, chantier.budget, AppColors.navy, fmt),
                const SizedBox(height: 12),
                _budgetBar(
                  'Budget réalisé',
                  budgetRealise,
                  chantier.budget,
                  ecart > 0 ? AppColors.statusDanger : AppColors.orange,
                  fmt,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Écart', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    Text(
                      '${ecart > 0 ? '+' : ''}${fmt.format(ecart)}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ecart > 0 ? AppColors.statusDanger : AppColors.statusOk,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Répartition par catégorie', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  '${MockData.depensesDuChantier(chantierId).where((d) => d.statut == StatutDepense.enAttente).length} dépense(s) en attente de validation, non comptabilisée(s) ci-dessous.',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                if (repartition.isEmpty)
                  const Text('Aucune dépense validée pour le moment.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13))
                else
                  ...repartition.entries.map((e) => _categorieRow(e.key, e.value, budgetRealise, fmt)),
              ],
            ),
          ),
        ),
      ],
    );

    if (embedded) return content;
    return Scaffold(appBar: AppBar(title: const Text('Budget')), body: content);
  }

  Widget _budgetBar(String label, double value, double max, Color color, NumberFormat fmt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            Text(fmt.format(value), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: max == 0 ? 0 : (value / max).clamp(0, 1),
            minHeight: 10,
            backgroundColor: AppColors.divider,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }

  Widget _categorieRow(String categorie, double montant, double total, NumberFormat fmt) {
    final pct = total == 0 ? 0.0 : montant / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(categorie, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(fmt.format(montant), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct.clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppColors.divider,
              valueColor: const AlwaysStoppedAnimation(AppColors.orange),
            ),
          ),
        ],
      ),
    );
  }
}
