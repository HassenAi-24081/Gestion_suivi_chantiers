import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../l10n/api_error_translator.dart';
import '../../l10n/app_localizations.dart';
import '../../models/utilisateur.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_form.dart';
import '../accueil_screen.dart';
import '../admin/admin_home_screen.dart';
import 'enterprise_register_screen.dart';
import 'forgot_password_screen.dart';

/// Écran de connexion — layout ported from the reference design's
/// `LoginScreen` (icon badge + title + subtitle, labeled rounded fields,
/// pill primary button, "OR" divider, secondary link) while keeping the
/// real authentication flow: form validation, ApiService.login, API
/// error translation/snackbar, and role-based redirect (Super Admin →
/// AdminHomeScreen, everyone else → AccueilScreen).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifiantController = TextEditingController();
  final _motDePasseController = TextEditingController();
  bool _motDePasseVisible = false;
  bool _chargement = false;

  @override
  void dispose() {
    _identifiantController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_formKey.currentState!.validate()) return;
    final t = AppLocalizations.of(context);
    setState(() => _chargement = true);
    try {
      final utilisateur = await ApiService.login(
        _identifiantController.text.trim(),
        _motDePasseController.text,
      );
      if (!mounted) return;
      // Un Super Admin n'a pas sa place dans l'expérience de terrain
      // (chantiers/tâches) : il est redirigé vers l'interface
      // d'administration dédiée. Voir AdminHomeScreen.
      final destination = utilisateur.role == RoleUtilisateur.superAdmin
          ? const AdminHomeScreen()
          : const AccueilScreen();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => destination),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(traduireErreurApi(context, e)),
            backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.networkErrorMessage),
          backgroundColor: AppColors.destructive,
        ),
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(LucideIcons.building2, size: 24, color: AppColors.primaryForeground),
                ),
                const SizedBox(height: 16),
                Text(t.appName, style: AppTheme.display(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  t.appTagline,
                  style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground),
                ),
                const SizedBox(height: 40),
                AppField(
                  label: t.identifierLabel,
                  child: TextFormField(
                    controller: _identifiantController,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: appFieldDecoration(placeholder: 'conducteur@btpmauritanie.mr').copyWith(
                      prefixIcon: Icon(Icons.mail_outline_rounded, size: 20, color: AppColors.mutedForeground),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? t.pleaseEnterIdentifier
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.passwordLabel,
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
                    validator: (v) =>
                        (v == null || v.isEmpty) ? t.pleaseEnterPassword : null,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                      ),
                      child: Text(
                        t.forgotPasswordLink,
                        style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.brand),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _seConnecter,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.loginButton),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border, height: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        t.orSeparator.toUpperCase(),
                        style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.mutedForeground, letterSpacing: 1.2),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border, height: 1)),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_user_outlined, size: 14, color: AppColors.success),
                    const SizedBox(width: 6),
                    Text(
                      t.secureLoginLabel,
                      style: AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EnterpriseRegisterScreen()),
                    ),
                    child: Text(
                      t.registerEnterpriseLink,
                      style: AppTheme.sans(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.mutedForeground),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
