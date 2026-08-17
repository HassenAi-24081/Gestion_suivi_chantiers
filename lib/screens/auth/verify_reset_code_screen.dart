import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../l10n/api_error_translator.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_icon_header.dart';
import '../../widgets/screen_header.dart';
import 'reset_password_screen.dart';

/// Écran « Code de vérification » — ÉTAPE 2/3, séparé de la saisie du
/// nouveau mot de passe (§ sécurité). UI ported from the reference
/// design's 6-box OTP input (auto-advance focus); the underlying
/// verification/resend calls and the short-lived single-use resetToken
/// hand-off to ResetPasswordScreen are unchanged.
class VerifyResetCodeScreen extends StatefulWidget {
  final String email;

  const VerifyResetCodeScreen({super.key, required this.email});

  @override
  State<VerifyResetCodeScreen> createState() => _VerifyResetCodeScreenState();
}

/// Convertit les chiffres arabes-indiens (٠-٩) et persans (۰-۹) — envoyés
/// par certains claviers configurés en arabe — vers leur équivalent
/// occidental 0-9. Sans cette normalisation, un clavier arabe pouvait
/// insérer ces glyphes tels quels dans les cases du code : ils passent au
/// travers d'un filtre `[0-9]` (donc rien ne s'affichait) ou, une fois
/// affichés avec la police de l'app, prennent une forme qui ne ressemble
/// pas au chiffre attendu (ex. « ٤ » ressemble à un 3 inversé, pas à un 4).
String _versChiffresOccidentaux(String input) {
  const arabesIndiens = '٠١٢٣٤٥٦٧٨٩';
  const persans = '۰۱۲۳۴۵۶۷۸۹';
  final buffer = StringBuffer();
  for (final ch in input.split('')) {
    final idxArabe = arabesIndiens.indexOf(ch);
    if (idxArabe != -1) {
      buffer.write(idxArabe.toString());
      continue;
    }
    final idxPersan = persans.indexOf(ch);
    if (idxPersan != -1) {
      buffer.write(idxPersan.toString());
      continue;
    }
    buffer.write(ch);
  }
  return buffer.toString();
}

/// Formatter appliqué à chaque case : normalise d'abord les chiffres
/// arabes-indiens/persans (voir `_versChiffresOccidentaux`), puis ne garde
/// que 0-9 — remplace `FilteringTextInputFormatter.digitsOnly`, qui
/// laissait passer/perdait ces glyphes au lieu de les convertir.
class _ChiffresOccidentauxFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final texte = _versChiffresOccidentaux(newValue.text).replaceAll(RegExp(r'[^0-9]'), '');
    return TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: texte.length),
    );
  }
}

class _VerifyResetCodeScreenState extends State<VerifyResetCodeScreen> {
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());
  bool _chargement = false;
  bool _envoiEnCours = false;

  /// Case actuellement focalisée (celle qui a le focus clavier en ce
  /// moment), mise à jour via les listeners posés sur chaque FocusNode
  /// dans initState. Sert à ne rendre cliquable que la case active — voir
  /// `_buildCase`.
  int? _focusedIndex;

  bool get _complete => _controllers.every((c) => c.text.isNotEmpty);
  String get _code => _controllers.map((c) => c.text).join();

  /// Index de la première case vide (ou 5 si les 6 sont déjà remplies) :
  /// détermine jusqu'où la saisie est autorisée. Les cases déjà remplies
  /// restent modifiables (pour corriger un chiffre), la prochaine case
  /// vide est ouverte, et les cases suivantes sont verrouillées tant que
  /// les précédentes ne sont pas remplies — la saisie doit rester
  /// séquentielle, on ne doit pas pouvoir « sauter » une case en tapant
  /// directement dessus (ce qui produisait des cases vides au milieu du
  /// code, ex. 5 5 _ 2 _ 8).
  int get _limiteSaisie {
    final idx = _controllers.indexWhere((c) => c.text.isEmpty);
    return idx == -1 ? 5 : idx;
  }

  /// Seule case réellement cliquable à un instant donné : celle qui a
  /// le focus si une case en a un, sinon la prochaine case attendue par
  /// la saisie séquentielle (voir `_limiteSaisie`). Toutes les autres
  /// cases — précédentes ET suivantes — sont verrouillées au tap tant
  /// que celle-ci a le focus (voir `_buildCase`).
  int get _indexActif => _focusedIndex ?? _limiteSaisie;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _nodes.length; i++) {
      _nodes[i].addListener(() {
        if (_nodes[i].hasFocus) {
          setState(() => _focusedIndex = i);
        } else if (_focusedIndex == i) {
          // La case perd le focus sans qu'une autre n'en prenne
          // immédiatement possession (ex. clavier fermé) : on retombe
          // sur la règle de saisie séquentielle par défaut.
          setState(() => _focusedIndex = null);
        }
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  void _onChanged(int i, String v) {
    // `_chiffresOccidentaux` normalise déjà les chiffres arabes-indiens/
    // persans en 0-9 (voir inputFormatters ci-dessous), mais on filtre une
    // seconde fois par sécurité (ex. collage déclenché avant que le
    // formatter n'ait tourné).
    final chiffres = _versChiffresOccidentaux(v).replaceAll(RegExp(r'[^0-9]'), '');

    if (chiffres.isEmpty) {
      // Case vidée par un retour arrière : rien à distribuer ici. Le
      // déplacement du focus vers la case précédente quand on appuie sur
      // retour arrière dans une case déjà vide est géré par le
      // `Focus.onKeyEvent` posé autour de chaque case (voir build ci-
      // dessous) : `onChanged` n'est jamais appelé dans ce cas précis,
      // faute de changement de valeur à signaler.
      setState(() {});
      return;
    }

    // Distribue chaque chiffre saisi à partir de la case courante : ce
    // chemin unique gère aussi bien la frappe normale (un seul chiffre)
    // que le collage d'un code complet reçu par SMS/e-mail (plusieurs
    // chiffres d'un coup, qu'une case seule ne peut pas accueillir).
    var position = i;
    for (final chiffre in chiffres.split('')) {
      if (position > 5) break;
      _controllers[position].text = chiffre;
      position++;
    }
    final dernierIndexRempli = (i + chiffres.length - 1).clamp(0, 5);
    if (dernierIndexRempli < 5) {
      _nodes[dernierIndexRempli + 1].requestFocus();
    } else {
      _nodes[dernierIndexRempli].unfocus();
    }
    setState(() {});
  }

  Future<void> _verifierCode() async {
    if (!_complete) return;
    final t = AppLocalizations.of(context);
    setState(() => _chargement = true);
    try {
      final resetToken = await ApiService.verifierCodeReinitialisation(
        email: widget.email,
        code: _code,
      );
      if (!mounted) return;
      // pushReplacement : une fois le code vérifié (et donc consommé côté
      // serveur), revenir en arrière sur cet écran n'aurait plus de sens.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ResetPasswordScreen(resetToken: resetToken)),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(traduireErreurApi(context, e)), backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.networkErrorMessage), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _renvoyerCode() async {
    final t = AppLocalizations.of(context);
    setState(() => _envoiEnCours = true);
    try {
      await ApiService.demanderReinitialisationMotDePasse(widget.email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.codeSentMessage), backgroundColor: AppColors.success),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(traduireErreurApi(context, e)), backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.networkErrorMessage), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  /// Construit une case du code. Seule la case active (`_indexActif`) est
  /// cliquable/focalisable : toutes les autres — y compris les cases déjà
  /// remplies avant ou après elle — sont verrouillées tant qu'elle a le
  /// focus, pour qu'on ne puisse jamais interagir avec deux cases à la
  /// fois ni sauter dans le désordre.
  Widget _buildCase(int i) {
    final filled = _controllers[i].text.isNotEmpty;
    final verrouillee = i != _indexActif;
    return IgnorePointer(
      ignoring: verrouillee,
      child: SizedBox(
        height: 56,
        child: Focus(
          onKeyEvent: (node, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.backspace &&
                _controllers[i].text.isEmpty &&
                i > 0) {
              _controllers[i - 1].clear();
              _nodes[i - 1].requestFocus();
              setState(() {});
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: TextField(
            controller: _controllers[i],
            focusNode: _nodes[i],
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            keyboardType: TextInputType.number,
            // Pas de curseur clignotant : sur une case à un seul chiffre,
            // affichée en gros et centrée, le caret n'apporte rien et
            // gênait la lisibilité du chiffre saisi.
            showCursor: false,
            // Normalise d'abord les chiffres arabes-indiens/persans (clavier
            // arabe) en 0-9, puis ne garde que des chiffres — voir
            // `_ChiffresOccidentauxFormatter`. Pas de maxLength ici, sinon un
            // code complet collé (SMS/e-mail) serait tronqué à 1 caractère
            // avant même d'atteindre onChanged — voir _onChanged pour la
            // distribution manuelle des chiffres entre les 6 cases.
            inputFormatters: [_ChiffresOccidentauxFormatter()],
            onTap: () => _controllers[i].selection =
                TextSelection(baseOffset: 0, extentOffset: _controllers[i].text.length),
            style: AppTheme.display(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: AppColors.secondary,
              // `isDense` + `contentPadding` explicite : sans ça, la
              // décoration Material par défaut (bordure + rempli, ~24px de
              // padding vertical) dépasse à elle seule la hauteur fixe de
              // 56 du SizedBox parent. Le chiffre se retrouve alors
              // repoussé hors de la zone visible et coupé en deux par le
              // bord de la case (« la moitié du chiffre est cachée »).
              // Un padding vertical nul + isDense garantit que le glyphe
              // tient entièrement et reste centré dans les 56px.
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                borderSide: BorderSide(color: filled ? AppColors.brand : AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                borderSide: BorderSide(color: filled ? AppColors.brand : AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                borderSide: BorderSide(color: AppColors.brand, width: 1.5),
              ),
            ),
            onChanged: (v) => _onChanged(i, v),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.verifyCodeTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthIconHeader(
                icon: LucideIcons.mailCheck,
                title: t.verifyCodeTitle,
                subtitle: '',
                subtitleWidget: RichText(
                  text: TextSpan(
                    style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.4),
                    children: [
                      TextSpan(text: '${t.verifyCodeSubtitle}\n'),
                      TextSpan(
                        text: widget.email,
                        style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.foreground),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              // Directionality forcée en LTR : un code de vérification se
              // lit toujours chiffre par chiffre de gauche à droite (SMS/
              // e-mail), quelle que soit la langue de l'app. Sans ce
              // wrapper, le Row hérite automatiquement du RTL en arabe
              // (voir main.dart) et inverse l'ordre visuel des 6 cases —
              // la première case saisie (premier chiffre du code) se
              // retrouve alors affichée à droite au lieu de la gauche,
              // ce qui fait apparaître le code dans le mauvais ordre.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    for (var i = 0; i < 6; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _buildCase(i),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_complete && !_chargement) ? _verifierCode : null,
                  style: ElevatedButton.styleFrom(
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                  ),
                  child: _chargement
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : Text(t.verifyCodeButton),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: TextButton(
                  onPressed: _envoiEnCours ? null : _renvoyerCode,
                  child: _envoiEnCours
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          t.resendCode,
                          style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.brand),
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
