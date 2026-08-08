import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/depense.dart';
import '../theme/app_theme.dart';

class BudgetScreen extends StatefulWidget {
  final String chantierId;
  final bool embedded;

  const BudgetScreen(
      {super.key, required this.chantierId, this.embedded = false});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  bool _chargement = true;
  String? _erreur;
  Chantier? _chantier;
  ChantierIndicateurs? _indicateurs;
  Map<String, double> _repartition = {};
  int _depensesEnAttente = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final chantier = await ApiService.fetchChantierById(widget.chantierId);
      final indicateurs = await ApiService.fetchIndicateurs(widget.chantierId);
      final repartition =
          await ApiService.fetchRepartitionParCategorie(widget.chantierId);
      final depenses =
          await ApiService.fetchDepensesDuChantier(widget.chantierId);
      final enAttente =
          depenses.where((d) => d.statut == StatutDepense.enAttente).length;
      if (!mounted) return;
      setState(() {
        _chantier = chantier;
        _indicateurs = indicateurs;
        _repartition = repartition;
        _depensesEnAttente = enAttente;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur =
            e is ApiException ? e.message : 'Impossible de charger le budget.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content;

    if (_chargement) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_erreur != null || _chantier == null || _indicateurs == null) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erreur ?? 'Budget indisponible.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              ElevatedButton(
                  onPressed: _charger, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    } else {
      final chantier = _chantier!;
      final indicateurs = _indicateurs!;
      final repartition = _repartition;
      final fmt = NumberFormat.currency(
          locale: 'fr_FR', symbol: 'MRU', decimalDigits: 0);

      final budgetRealise = indicateurs.budgetRealise;
      final ecart = budgetRealise - chantier.budget;
      final tauxConsommation = indicateurs.tauxConsommationBudget;
      final seuilDepasse = tauxConsommation > chantier.seuilAlerteBudget;

      content = RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (seuilDepasse)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.statusDanger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.statusDanger.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.statusDanger),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Seuil d\'alerte budgétaire dépassé (>${(chantier.seuilAlerteBudget * 100).toStringAsFixed(0)}% du budget prévu consommé).',
                        style: const TextStyle(
                            color: AppColors.statusDanger,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600),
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
                    const Text('Prévu vs réalisé',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 4),
                    const Text(
                      'Le réalisé ne compte que les dépenses validées.',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    _budgetBar('Budget prévu', chantier.budget, chantier.budget,
                        AppColors.navy, fmt),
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
                        const Text('Écart',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                        Text(
                          '${ecart > 0 ? '+' : ''}${fmt.format(ecart)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: ecart > 0
                                ? AppColors.statusDanger
                                : AppColors.statusOk,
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
                    const Text('Répartition par catégorie',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      '$_depensesEnAttente dépense(s) en attente de validation, non comptabilisée(s) ci-dessous.',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    if (repartition.isEmpty)
                      const Text('Aucune dépense validée pour le moment.',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 13))
                    else
                      ...repartition.entries.map((e) =>
                          _categorieRow(e.key, e.value, budgetRealise, fmt)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (widget.embedded) return content;
    return Scaffold(appBar: AppBar(title: const Text('Budget')), body: content);
  }

  Widget _budgetBar(
      String label, double value, double max, Color color, NumberFormat fmt) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary)),
            Text(fmt.format(value),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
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

  Widget _categorieRow(
      String categorie, double montant, double total, NumberFormat fmt) {
    final pct = total == 0 ? 0.0 : montant / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(categorie,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
              Text(fmt.format(montant),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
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
