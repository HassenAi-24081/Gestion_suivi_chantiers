import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/permissions.dart';
import '../theme/app_theme.dart';
import '../widgets/app_progress_bar.dart';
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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadDashboardError;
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
    final t = AppLocalizations.of(context);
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
              Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.mutedForeground),
              const SizedBox(height: 12),
              Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: Text(t.retry)),
            ],
          ),
        ),
      );
    }
    if (_chantiers.isEmpty) {
      return Center(
        child: Text(t.noSiteYet, style: AppTheme.sans(color: AppColors.mutedForeground)),
      );
    }

    final langCode = Localizations.localeOf(context).languageCode;
    final fmt = NumberFormat.compactCurrency(
        locale: langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR'), symbol: 'MRU');
    final avancementMoyen =
        _chantiers.map((c) => _indicateurs[c.id]?.avancementReel ?? 0).reduce((a, b) => a + b) / _chantiers.length;
    final peutVoirBudget = ApiService.utilisateurCourant.can(Permission.budgetConsulter);
    final budgetPrevuTotal = _chantiers.map((c) => c.budget).reduce((a, b) => a + b);
    final budgetRealiseTotal =
        _chantiers.map((c) => _indicateurs[c.id]?.budgetRealise ?? 0).reduce((a, b) => a + b);
    final chantiersOk = _chantiers.where((c) => (_indicateurs[c.id]?.indicateurSante ?? Indicateur.ok) == Indicateur.ok).length;
    final alertesActives = _chantiers.length - chantiersOk;
    final courbePlanifiee = _courbeMoyenne(_chantiers.map((c) => _indicateurs[c.id]?.courbePlanifiee ?? const []).toList());
    final courbeReelle = _courbeMoyenne(_chantiers.map((c) => _indicateurs[c.id]?.courbeReelle ?? const []).toList());

    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          // Carte dégradée « vue d'ensemble » — porte l'avancement moyen
          // pondéré et 3 indicateurs clés en un coup d'œil.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(AppRadius.xxxl)),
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
                            t.multiSiteView.toUpperCase(),
                            style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7), letterSpacing: 1.2),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${avancementMoyen.toStringAsFixed(0)}%',
                            style: AppTheme.display(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            t.globalProgressLabel,
                            style: AppTheme.sans(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                          ),
                        ],
                      ),
                    ),
                    ProgressRing(
                      value: avancementMoyen.round(),
                      child: Text('${avancementMoyen.toStringAsFixed(0)}%',
                          style: AppTheme.display(fontSize: 14, color: Colors.white)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _StatChip(label: t.activeSitesLabel, value: '${_chantiers.length}'),
                    const SizedBox(width: 8),
                    _StatChip(label: t.activeAlertsLabel, value: '$alertesActives'),
                    if (peutVoirBudget) ...[
                      const SizedBox(width: 8),
                      _StatChip(label: t.budgetConsumedLabel, value: fmt.format(budgetRealiseTotal)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _kpiCard(
                  t.activeSitesLabel,
                  '${_chantiers.length}',
                  LucideIcons.building2,
                  AppColors.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _kpiCard(
                  t.activeAlertsLabel,
                  '$alertesActives',
                  LucideIcons.bell,
                  AppColors.destructive,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AlertesScreen()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (courbePlanifiee.isNotEmpty && courbeReelle.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.globalProgressPlannedVsReal, style: AppTheme.display(fontSize: 15)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _legendDot(AppColors.mutedForeground, t.plannedLabel),
                      const SizedBox(width: 16),
                      _legendDot(AppColors.brand, t.realLabel),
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
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(t.multiSiteView, style: AppTheme.display(fontSize: 17)),
              if (peutVoirBudget)
                Text(t.totalPlannedBudget(fmt.format(budgetPrevuTotal)),
                    style: AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground)),
            ],
          ),
          const SizedBox(height: 12),
          ..._chantiers.map((c) {
            final indicateurs = _indicateurs[c.id];
            final avancementReel = indicateurs?.avancementReel ?? 0;
            final avancementTheorique = indicateurs?.avancementTheorique ?? 0;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.xl),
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
                            Text(c.nom, style: AppTheme.sans(fontWeight: FontWeight.w600, fontSize: 13.5)),
                            const SizedBox(height: 4),
                            Text(
                              t.realVsTheoreticalProgress(
                                  avancementReel.toStringAsFixed(0), avancementTheorique.toStringAsFixed(0)),
                              style: AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground),
                            ),
                          ],
                        ),
                      ),
                      Icon(LucideIcons.chevronRight, size: 18, color: AppColors.mutedForeground),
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
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, color: color, size: 17),
                  ),
                  if (onTap != null)
                    Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
                ],
              ),
              const SizedBox(height: 10),
              Text(value, style: AppTheme.display(fontSize: 19)),
              const SizedBox(height: 2),
              Text(label, style: AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(width: 14, height: 2, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(1))),
        const SizedBox(width: 6),
        Text(label, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  const _StatChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(AppRadius.xl)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0)),
            const SizedBox(height: 4),
            Text(label,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.sans(fontSize: 10.5, color: Colors.white.withValues(alpha: 0.75))),
          ],
        ),
      ),
    );
  }
}
