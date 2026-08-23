import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/depense.dart';
import '../models/permissions.dart';
import '../theme/app_theme.dart';
import '../widgets/app_progress_bar.dart';
import 'creer_depense_screen.dart';
import 'depense_detail_screen.dart';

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
  List<Depense> _depenses = [];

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
      if (!mounted) return;
      setState(() {
        _chantier = chantier;
        _indicateurs = indicateurs;
        _repartition = repartition;
        _depenses = depenses;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur =
            e is ApiException ? e.message : AppLocalizations.of(context).loadBudgetError;
        _chargement = false;
      });
    }
  }

  /// Ouvre le formulaire d'ajout de dépense (voir CreerDepenseScreen) et
  /// recharge le budget au retour si une dépense a été créée — la nouvelle
  /// dépense est validée immédiatement côté serveur, donc `_charger()`
  /// récupère un `budgetRealise` déjà à jour, ce qui répercute
  /// automatiquement la déduction sur le budget restant affiché ici.
  Future<void> _ouvrirCreationDepense() async {
    final cree = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreerDepenseScreen(chantierId: widget.chantierId),
      ),
    );
    if (cree == true) {
      _charger();
    }
  }

  Widget _boutonAjouterDepense() {
    return GestureDetector(
      onTap: _chargement ? null : _ouvrirCreationDepense,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: Icon(LucideIcons.plus, size: 18, color: AppColors.primaryForeground),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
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
              Text(_erreur ?? t.budgetUnavailable,
                  textAlign: TextAlign.center,
                  style: AppTheme.sans(color: AppColors.mutedForeground)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: Text(t.retry)),
            ],
          ),
        ),
      );
    } else {
      final chantier = _chantier!;
      final indicateurs = _indicateurs!;
      final repartition = _repartition;
      final langCode = Localizations.localeOf(context).languageCode;
      final fmt = NumberFormat.currency(
          locale: langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR'),
          symbol: 'MRU',
          decimalDigits: 0);

      final budgetRealise = indicateurs.budgetRealise;
      final ecart = budgetRealise - chantier.budget;
      final tauxConsommation = indicateurs.tauxConsommationBudget;
      final pctConsomme = (tauxConsommation * 100).round();
      final seuilDepasse = tauxConsommation > chantier.seuilAlerteBudget;

      content = RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (ApiService.utilisateurCourant.can(Permission.depensesCreer))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _boutonAjouterDepense(),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(AppRadius.xxxl)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.actualBudgetLabel.toUpperCase(),
                      style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7), letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  Text(fmt.format(budgetRealise),
                      style: AppTheme.display(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0)),
                  const SizedBox(height: 4),
                  Text('${t.plannedBudgetLabel}: ${fmt.format(chantier.budget)}',
                      style: AppTheme.sans(fontSize: 14, color: Colors.white.withValues(alpha: 0.75))),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 8,
                      color: Colors.white.withValues(alpha: 0.25),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: (tauxConsommation).clamp(0, 1),
                        child: Container(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('$pctConsomme% ${t.actualBudgetLabel.toLowerCase()}',
                      style: AppTheme.sans(fontSize: 14, color: Colors.white.withValues(alpha: 0.85))),
                ],
              ),
            ),
            if (seuilDepasse) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.destructiveMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.destructive.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.triangleAlert, color: AppColors.destructive, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        t.alertThresholdExceededMessage((chantier.seuilAlerteBudget * 100).toStringAsFixed(0)),
                        style: AppTheme.sans(color: AppColors.destructive, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(ecart > 0 ? LucideIcons.trendingUp : LucideIcons.trendingDown,
                          size: 16, color: ecart > 0 ? AppColors.destructive : AppColors.success),
                      const SizedBox(width: 6),
                      Text(t.gapLabel,
                          style: AppTheme.sans(fontSize: 12, fontWeight: FontWeight.w600, color: ecart > 0 ? AppColors.destructive : AppColors.success)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('${ecart > 0 ? '+' : ''}${fmt.format(ecart)}',
                      style: AppTheme.display(fontSize: 17, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(t.breakdownByCategoryTitle.toUpperCase(),
                style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
            const SizedBox(height: 12),
            if (repartition.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(t.noValidatedExpenseYet, style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 13)),
              )
            else
              for (final e in repartition.entries) _categorieRow(e.key, e.value, budgetRealise, fmt),
            const SizedBox(height: 24),
            Text(t.expensesListTitle.toUpperCase(),
                style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
            const SizedBox(height: 12),
            if (_depenses.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(t.noExpenseYet, style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 13)),
              )
            else
              for (final d in _depenses) _depenseRow(context, d, fmt),
          ],
        ),
      );
    }

    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text(t.budgetTabLabel),
        actions: [
          if (!_chargement &&
              _erreur == null &&
              ApiService.utilisateurCourant.can(Permission.depensesCreer))
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: _boutonAjouterDepense()),
            ),
        ],
      ),
      body: content,
    );
  }

  Widget _depenseRow(BuildContext context, Depense depense, NumberFormat fmt) {
    final langCode = Localizations.localeOf(context).languageCode;
    final dateLocale = langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => DepenseDetailScreen(depense: depense)),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadius.md)),
                  child: Icon(
                    depense.justificatif != null && depense.justificatif!.isNotEmpty
                        ? LucideIcons.receipt
                        : LucideIcons.wallet,
                    size: 17,
                    color: AppColors.brand,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(depense.categorie,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.sans(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(DateFormat('d MMM yyyy', dateLocale).format(depense.date),
                          style: AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(fmt.format(depense.montant), style: AppTheme.sans(fontSize: 13.5, fontWeight: FontWeight.w700)),
                const SizedBox(width: 4),
                Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _categorieRow(String categorie, double montant, double total, NumberFormat fmt) {
    final pct = total == 0 ? 0 : ((montant / total) * 100).round();
    final depasse = pct > 90;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(categorie, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
              Text('$pct%', style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
            ],
          ),
          const SizedBox(height: 8),
          AppProgressBar(value: pct, barColor: depasse ? AppColors.warning : AppColors.brand),
          const SizedBox(height: 6),
          Text(fmt.format(montant), style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}
