import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/depense.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_viewer.dart';
import '../widgets/screen_header.dart';

/// Consultation en lecture seule d'une dépense : motif/description, montant,
/// date, statut et justificatif (photo du paiement/facture/reçu, le cas
/// échéant) — ouverte en tapant une ligne de la liste des dépenses dans
/// BudgetScreen. Le nom de l'auteur est résolu au mieux (best-effort,
/// silencieux en cas d'échec) via ApiService.fetchUtilisateurById, sur le
/// même principe que RapportDetailScreen pour ses photos.
class DepenseDetailScreen extends StatefulWidget {
  final Depense depense;

  const DepenseDetailScreen({super.key, required this.depense});

  @override
  State<DepenseDetailScreen> createState() => _DepenseDetailScreenState();
}

class _DepenseDetailScreenState extends State<DepenseDetailScreen> {
  String? _nomAuteur;

  @override
  void initState() {
    super.initState();
    _chargerAuteur();
  }

  Future<void> _chargerAuteur() async {
    try {
      final utilisateur = await ApiService.fetchUtilisateurById(widget.depense.utilisateurId);
      if (!mounted) return;
      setState(() => _nomAuteur = utilisateur.nomComplet);
    } catch (_) {
      // Échec silencieux : la section "Auteur" ne s'affiche simplement pas
      // plutôt que de bloquer la consultation du reste de la dépense.
    }
  }

  Color _statutColor(StatutDepense statut) => switch (statut) {
        StatutDepense.validee => AppColors.success,
        StatutDepense.refusee => AppColors.destructive,
        StatutDepense.enAttente => AppColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final d = widget.depense;
    final langCode = Localizations.localeOf(context).languageCode;
    final locale = langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR');
    final fmtMontant = NumberFormat.currency(
        locale: locale, symbol: 'MRU', decimalDigits: 0);
    final couleurStatut = _statutColor(d.statut);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.expenseDetailTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: couleurStatut.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(d.statut.label,
                    style: AppTheme.sans(fontSize: 12, fontWeight: FontWeight.w700, color: couleurStatut)),
              ),
              const SizedBox(height: 20),
              Text(t.expenseReasonLabel.toUpperCase(),
                  style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
              const SizedBox(height: 6),
              Text(d.categorie, style: AppTheme.display(fontSize: 20, fontWeight: FontWeight.w700, height: 1.2)),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(AppRadius.xxxl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.expenseAmountLabel.toUpperCase(),
                        style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.7), letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    Text(fmtMontant.format(d.montant),
                        style: AppTheme.display(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Metric(
                      icon: LucideIcons.calendarDays,
                      label: t.expenseDateLabel,
                      value: DateFormat('d MMM yyyy', locale).format(d.date),
                    ),
                  ),
                  if (_nomAuteur != null) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Metric(icon: Icons.person_outline, label: t.authorLabel, value: _nomAuteur!),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),
              Text(t.expenseReceiptSectionTitle.toUpperCase(),
                  style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
              const SizedBox(height: 8),
              if (d.justificatif == null || d.justificatif!.isEmpty)
                Text(t.noReceiptProvided, style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.5))
              else
                GestureDetector(
                  onTap: () => showPhotoViewer(context, d.justificatif!),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      width: double.infinity,
                      height: 220,
                      color: AppColors.secondary,
                      child: Image.network(
                        d.justificatif!,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                        },
                        errorBuilder: (context, error, stack) => Center(
                          child: Icon(Icons.broken_image_outlined, color: AppColors.mutedForeground, size: 32),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Metric({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.brand),
          const SizedBox(height: 8),
          Text(value, overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 15, fontWeight: FontWeight.w700, height: 1.0)),
          const SizedBox(height: 2),
          Text(label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}
