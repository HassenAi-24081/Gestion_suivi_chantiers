import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';

/// Écran « Mot de passe oublié ? », dans le même style que LoginScreen.
///
/// Deux étapes :
/// 1. Saisie de l'e-mail → POST /api/auth/mot-de-passe-oublie, qui envoie
///    un code à 6 chiffres (voir PasswordResetNotifier côté backend — pour
///    l'instant journalisé côté serveur faute de service e-mail/SMS
///    configuré dans ce projet, en attendant un vrai fournisseur).
/// 2. Saisie du code + nouveau mot de passe → POST
///    /api/auth/reinitialiser-mot-de-passe, puis retour à l'écran de
///    connexion.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _motDePasseVisible = false;
  bool _etapeCode = false; // false = saisie e-mail, true = saisie code + nouveau mot de passe
  bool _chargement = false;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _motDePasseController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _demanderCode() async {
    if (!_emailFormKey.currentState!.validate()) return;
    setState(() => _chargement = true);
    try {
      await ApiService.demanderReinitialisationMotDePasse(_emailController.text.trim());
      if (!mounted) return;
      setState(() => _etapeCode = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Si un compte existe avec cet e-mail, un code vient de lui être envoyé.'),
          backgroundColor: AppColors.statusOk,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de contacter le serveur. Vérifiez votre connexion.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _reinitialiser() async {
    if (!_resetFormKey.currentState!.validate()) return;
    setState(() => _chargement = true);
    try {
      await ApiService.reinitialiserMotDePasse(
        email: _emailController.text.trim(),
        code: _codeController.text.trim(),
        nouveauMotDePasse: _motDePasseController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mot de passe réinitialisé. Vous pouvez vous connecter.'),
          backgroundColor: AppColors.statusOk,
        ),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de contacter le serveur. Vérifiez votre connexion.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mot de passe oublié')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      _etapeCode ? Icons.password_rounded : Icons.mail_lock_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _etapeCode ? 'Saisissez le code reçu' : 'Réinitialiser le mot de passe',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _etapeCode
                      ? 'Un code à 6 chiffres a été envoyé à ${_emailController.text.trim()}. Il est valide 15 minutes.'
                      : 'Indiquez l\'e-mail associé à votre compte : nous vous enverrons un code de vérification.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 32),
                if (!_etapeCode) _buildEtapeEmail() else _buildEtapeReinitialisation(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEtapeEmail() {
    return Form(
      key: _emailFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('E-mail'),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
              hintText: 'conducteur@btpmauritanie.mr',
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.isEmpty) return 'Veuillez saisir votre e-mail';
              if (!value.contains('@') || !value.contains('.')) {
                return 'Adresse e-mail invalide';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _chargement ? null : _demanderCode,
            child: _chargement
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : const Text('Envoyer le code'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Retour à la connexion'),
          ),
        ],
      ),
    );
  }

  Widget _buildEtapeReinitialisation() {
    return Form(
      key: _resetFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _fieldLabel('Code de vérification'),
          TextFormField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: AppColors.textPrimary,
            ),
            decoration: const InputDecoration(counterText: '', hintText: '••••••'),
            validator: (v) {
              final value = v?.trim() ?? '';
              if (value.length != 6) return 'Le code contient 6 chiffres';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _fieldLabel('Nouveau mot de passe'),
          TextFormField(
            controller: _motDePasseController,
            obscureText: !_motDePasseVisible,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _motDePasseVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _motDePasseVisible = !_motDePasseVisible),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Veuillez saisir un mot de passe';
              if (v.length < 6) return 'Au moins 6 caractères';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _fieldLabel('Confirmer le mot de passe'),
          TextFormField(
            controller: _confirmationController,
            obscureText: !_motDePasseVisible,
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
            ),
            validator: (v) {
              if (v != _motDePasseController.text) return 'Les mots de passe ne correspondent pas';
              return null;
            },
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _chargement ? null : _reinitialiser,
            child: _chargement
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                  )
                : const Text('Réinitialiser le mot de passe'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _chargement
                ? null
                : () async {
                    await _demanderCode();
                  },
            child: const Text('Renvoyer le code'),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      );
}
