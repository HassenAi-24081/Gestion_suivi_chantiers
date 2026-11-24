import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';

/// Écran "Conditions d'utilisation" — texte statique des CGU, accessible
/// depuis Profil, Paramètres et À propos.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  List<_Section> _sections(AppLocalizations t) => [
        _Section(t.termsSection1Title, t.termsSection1Body),
        _Section(t.termsSection2Title, t.termsSection2Body),
        _Section(t.termsSection3Title, t.termsSection3Body),
        _Section(t.termsSection4Title, t.termsSection4Body),
        _Section(t.termsSection5Title, t.termsSection5Body),
        _Section(t.termsSection6Title, t.termsSection6Body),
        _Section(t.termsSection7Title, t.termsSection7Body),
        _Section(t.termsSection8Title, t.termsSection8Body),
        _Section(t.termsSection9Title, t.termsSection9Body),
        _Section(t.termsSection10Title, t.termsSection10Body),
      ];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.termsOfUseLabel),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              t.termsLastUpdated,
              style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 12.5, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 20),
            for (final section in _sections(t)) ...[
              Text(section.titre, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(section.corps, style: AppTheme.sans(fontSize: 13.5, height: 1.55, color: AppColors.foreground)),
              const SizedBox(height: 22),
            ],
          ],
        ),
      ),
    );
  }
}

class _Section {
  final String titre;
  final String corps;
  const _Section(this.titre, this.corps);
}

