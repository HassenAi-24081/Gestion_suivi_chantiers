import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/s_curve_chart.dart';
import 'chantier_detail_screen.dart';
import 'alertes_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _chargement = true;
  String? _erreur;
  List<Chantier> _chantiers = [];
  Map<String, ChantierIndicateurs> _indicateurs = {};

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
      final chantiers = await ApiService.fetchChantiers();
      final indicateurs = await ApiService.fetchIndicateursPourChantiers(chantiers);
      if (!mounted) return;
      setState(() {
        _chantiers = chantiers;
        _indicateurs = indicateurs;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger le dashboard.';
        _chargement = false;
      });
    }
  }

  /// Moyenne point par point des courbes en S de chaque chantier — une
  /// approximation raisonnable d'une courbe "globale" tant qu'il n'existe
  /// pas d'agrégat multi-chantiers côté serveur.
  List<double> _courbeMoyenne(List<List<double>> courbes) {
    if (courbes.isEmpty) return const [];
    final longueur = courbes.map((c) => c.length).reduce((a, b) => a < b ? a : b);
    return List.generate(longueur, (i) {
      final somme = courbes.fold<double>(0, (s, c) => s + c[i]);
      return somme / courbes.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    }
    if (_chantiers.isEmpty) {
      return const Center(
        child: Text('Aucun chantier pour le moment.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    final fmt = NumberFormat.compactCurrency(locale: 'fr_FR', symbol: 'MRU');
    final avancementMoyen =
        _chantiers.map((c) => _indicateurs[c.id]?.avancementReel ?? 0).reduce((a, b) => a + b) / _chantiers.length;
    final budgetPrevuTotal = _chantiers.map((c) => c.budget).reduce((a, b) => a + b);
    final budgetRealiseTotal =
        _chantiers.map((c) => _indicateurs[c.id]?.budgetRealise ?? 0).reduce((a, b) => a + b);
    final alertesActives =
        _chantiers.where((c) => (_indicateurs[c.id]?.indicateurSante ?? Indicateur.ok) != Indicateur.ok).length;
    final courbePlanifiee = _courbeMoyenne(_chantiers.map((c) => _indicateurs[c.id]?.courbePlanifiee ?? const []).toList());
    final courbeReelle = _courbeMoyenne(_chantiers.map((c) => _indicateurs[c.id]?.courbeReelle ?? const []).toList());

    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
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
                  '${_chantiers.length}',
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
          if (courbePlanifiee.isNotEmpty && courbeReelle.isNotEmpty)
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
                      planifie: courbePlanifiee,
                      reel: courbeReelle,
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
          ..._chantiers.map((c) {
            final indicateurs = _indicateurs[c.id];
            final avancementReel = indicateurs?.avancementReel ?? 0;
            final avancementTheorique = indicateurs?.avancementTheorique ?? 0;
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
                      StatusBadge(indicateur: indicateurs?.indicateurSante ?? Indicateur.ok, compact: true),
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
      ),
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
