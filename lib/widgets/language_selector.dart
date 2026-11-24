import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../l10n/locale_controller.dart';

/// Sélecteur de langue prêt à l'emploi pour l'écran Paramètres — liste les
/// 3 langues prises en charge (français, arabe, anglais), coche la langue
/// active et persiste immédiatement le choix via [LocaleController.definir].
///
/// Usage (dans l'écran Paramètres existant) :
/// ```dart
/// ListTile(
///   leading: const Icon(Icons.language),
///   title: Text(AppLocalizations.of(context).languageLabel),
///   subtitle: Text(LocaleController.langue.value.libelle(context)),
///   onTap: () => showModalBottomSheet(
///     context: context,
///     builder: (_) => const LanguageSelector(),
///   ),
/// )
/// ```
class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ValueListenableBuilder<LangueApp>(
      valueListenable: LocaleController.langue,
      builder: (context, langueActive, _) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    t.chooseLanguageTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              _OptionLangue(
                langue: LangueApp.francais,
                libelle: t.languageFrench,
                active: langueActive == LangueApp.francais,
              ),
              _OptionLangue(
                langue: LangueApp.arabe,
                libelle: t.languageArabic,
                active: langueActive == LangueApp.arabe,
              ),
              _OptionLangue(
                langue: LangueApp.anglais,
                libelle: t.languageEnglish,
                active: langueActive == LangueApp.anglais,
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _OptionLangue extends StatelessWidget {
  final LangueApp langue;
  final String libelle;
  final bool active;

  const _OptionLangue({required this.langue, required this.libelle, required this.active});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(libelle),
      trailing: active ? const Icon(Icons.check_circle, color: Colors.teal) : null,
      onTap: () async {
        await LocaleController.definir(langue);
        if (context.mounted) Navigator.of(context).pop();
      },
    );
  }
}
