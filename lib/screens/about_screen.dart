import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';
import 'terms_screen.dart';

/// Écran "À propos de l'application" — identité de l'app, version et
/// crédits. Accessible depuis Profil et Paramètres.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final features = [
      (LucideIcons.building2, t.featureSitesTitle, t.featureSitesDesc),
      (LucideIcons.listChecks, t.featureTasksTeamsTitle, t.featureTasksTeamsDesc),
      (LucideIcons.fileText, t.featureReportsTitle, t.featureReportsDesc),
      (LucideIcons.bell, t.featureAlertsTitle, t.featureAlertsDesc),
      (LucideIcons.cloudOff, t.featureOfflineTitle, t.featureOfflineDesc),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.aboutAppLabel),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(28)),
                      child: Icon(LucideIcons.building2, size: 40, color: AppColors.primaryForeground),
                    ),
                    const SizedBox(height: 16),
                    Text('BuildTrack', style: AppTheme.display(fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('${t.versionPrefix} $_version', style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.missionTitle, style: AppTheme.sans(fontWeight: FontWeight.w700, fontSize: 14.5)),
                      const SizedBox(height: 8),
                      Text(t.missionBody, style: AppTheme.sans(fontSize: 13, height: 1.5, color: AppColors.mutedForeground)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.whatsInsideLabel.toUpperCase(),
                        style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: features.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.05),
                      itemBuilder: (context, i) {
                        final (icon, title, desc) = features[i];
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.brandMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
                                child: Icon(icon, size: 18, color: AppColors.brand),
                              ),
                              const SizedBox(height: 10),
                              Text(title, style: AppTheme.sans(fontSize: 13, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(desc, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground, height: 1.3)),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Column(
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TermsScreen())),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(LucideIcons.fileText, size: 18, color: AppColors.mutedForeground),
                            const SizedBox(width: 12),
                            Text(t.termsOfUseLabel, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(t.copyrightText, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
