import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../l10n/locale_controller.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/language_selector.dart';
import '../widgets/screen_header.dart';
import '../widgets/settings_rows.dart';
import 'about_screen.dart';
import 'synchronisation_screen.dart';
import 'terms_screen.dart';

/// Écran "Paramètres" — préférences générales, données/synchronisation et
/// informations sur l'application.
class ParametresScreen extends StatefulWidget {
  const ParametresScreen({super.key});

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen> {
  bool _notifications = true;
  bool _syncAuto = true;

  String _libelleLangue(AppLocalizations t, LangueApp langue) =>
      switch (langue) {
        LangueApp.francais => t.languageFrench,
        LangueApp.anglais => t.languageEnglish,
        LangueApp.arabe => t.languageArabic,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.settingsTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SettingsSection(
                title: t.generalSection,
                child: Column(
                  children: [
                    ValueListenableBuilder<LangueApp>(
                      valueListenable: LocaleController.langue,
                      builder: (context, langueActive, _) {
                        return SelectRow(
                          label: t.languageLabel,
                          value: _libelleLangue(t, langueActive),
                          // Changer la langue ici met immédiatement à jour
                          // TOUTE l'application (locale persistée via
                          // LocaleController, écoutée par MaterialApp dans
                          // main.dart) — pas besoin de redémarrer.
                          onTap: () => showModalBottomSheet(
                            context: context,
                            builder: (_) => const LanguageSelector(),
                          ),
                        );
                      },
                    ),
                    ToggleRowItem(
                      label: t.notificationsLabel,
                      sub: '',
                      on: _notifications,
                      onChanged: (v) => setState(() => _notifications = v),
                    ),
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: ThemeController.mode,
                      builder: (context, mode, _) {
                        return ToggleRowItem(
                          label: t.darkModeLabel,
                          sub: '',
                          on: mode == ThemeMode.dark,
                          last: true,
                          onChanged: (v) =>
                              setState(() => ThemeController.toggle(v)),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SettingsSection(
                title: t.dataSection,
                child: Column(
                  children: [
                    ToggleRowItem(
                      label: t.autoSyncLabel,
                      sub: t.autoSyncSubtitle,
                      on: _syncAuto,
                      onChanged: (v) => setState(() => _syncAuto = v),
                    ),
                    LinkRow(
                      icon: LucideIcons.refreshCw,
                      label: t.syncStatusLabel,
                      last: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const SynchronisationScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              SettingsSection(
                title: t.aboutSection,
                child: Column(
                  children: [
                    SelectRow(label: t.appVersionLabel, value: '1.0.0'),
                    LinkRow(
                      icon: LucideIcons.info,
                      label: t.aboutAppLabel,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      ),
                    ),
                    LinkRow(
                      icon: LucideIcons.fileText,
                      label: t.termsOfUseLabel,
                      last: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const TermsScreen()),
                      ),
                    ),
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
