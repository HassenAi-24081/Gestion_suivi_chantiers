import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../l10n/api_error_translator.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_form.dart';
import '../../widgets/auth_icon_header.dart';
import '../../widgets/screen_header.dart';
import 'verify_reset_code_screen.dart';

/// Écran « Mot de passe oublié ? » — ÉTAPE 1/3 : saisie de l'email
/// uniquement. Layout ported from the reference design; the backend
/// still verifies the email matches an existing account BEFORE sending
/// anything (see AuthController#motDePasseOublie).
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _chargement = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _demanderCode() async {
    if (!_formKey.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    final email = _emailController.text.trim();
    setState(() => _chargement = true);
    try {
      await ApiService.demanderReinitialisationMotDePasse(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.codeSentMessage), backgroundColor: AppColors.success),
      );
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VerifyResetCodeScreen(email: email)),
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.forgotPasswordTitle),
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
                  icon: LucideIcons.keyRound,
                  title: t.forgotPasswordTitle,
                  subtitle: t.forgotPasswordSubtitle,
                ),
                const SizedBox(height: 32),
                AppField(
                  label: t.emailLabel,
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: appFieldDecoration(placeholder: 'conducteur@btpmauritanie.mr').copyWith(
                      prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: AppColors.mutedForeground),
                    ),
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return t.fieldRequired;
                      if (!value.contains('@') || !value.contains('.')) return t.invalidEmail;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _demanderCode,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.sendCodeButton),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(t.backToLogin),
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
