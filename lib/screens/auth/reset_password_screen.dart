import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../l10n/api_error_translator.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_form.dart';
import '../../widgets/auth_icon_header.dart';
import '../../widgets/screen_header.dart';

/// Écran « Nouveau mot de passe » — ÉTAPE 3/3. Layout ported from the
/// reference design; validation intentionally stays exactly aligned with
/// the backend's `@Size(min = 8)` constraint on `ResetPasswordRequest`
/// (see comment on the validator below) — a password accepted here must
/// always be accepted by the API, so no extra client-only rules
/// (uppercase/digit) were added beyond what the reference mockup showed
/// decoratively.
class ResetPasswordScreen extends StatefulWidget {
  final String resetToken;

  const ResetPasswordScreen({super.key, required this.resetToken});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();
  bool _motDePasseVisible = false;
  bool _chargement = false;

  @override
  void dispose() {
    _motDePasseController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _reinitialiser() async {
    if (!_formKey.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    setState(() => _chargement = true);
    try {
      await ApiService.reinitialiserMotDePasse(
        resetToken: widget.resetToken,
        nouveauMotDePasse: _motDePasseController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.passwordResetSuccess), backgroundColor: AppColors.success),
      );
      // Retour à l'écran de connexion (racine de la pile depuis
      // SplashScreen), en sautant les écrans « Mot de passe oublié » et
      // « Code de vérification » désormais sans objet.
      Navigator.of(context).popUntil((route) => route.isFirst);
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.resetPasswordTitle),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AuthIconHeader(
                  icon: LucideIcons.lock,
                  title: t.resetPasswordTitle,
                  subtitle: t.resetPasswordSubtitle,
                ),
                const SizedBox(height: 32),
                AppField(
                  label: t.newPasswordLabel,
                  child: TextFormField(
                    controller: _motDePasseController,
                    obscureText: !_motDePasseVisible,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: appFieldDecoration().copyWith(
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.mutedForeground),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _motDePasseVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          size: 20,
                          color: AppColors.mutedForeground,
                        ),
                        onPressed: () => setState(() => _motDePasseVisible = !_motDePasseVisible),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return t.fieldRequired;
                      // Doit rester alignée avec la validation serveur
                      // (@Size(min = 8) sur ResetPasswordRequest côté
                      // backend) — un mot de passe accepté ici doit
                      // toujours être accepté par l'API.
                      if (v.length < 8) return t.passwordTooShort;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.confirmPasswordLabel,
                  child: TextFormField(
                    controller: _confirmationController,
                    obscureText: !_motDePasseVisible,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: appFieldDecoration().copyWith(
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.mutedForeground),
                    ),
                    validator: (v) {
                      if (v != _motDePasseController.text) return t.passwordsDoNotMatch;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _reinitialiser,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.resetPasswordButton),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
