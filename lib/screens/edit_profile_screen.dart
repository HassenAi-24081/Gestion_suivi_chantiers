import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/app_form.dart';
import '../widgets/screen_header.dart';

/// Écran "Modifier mes informations" — édition self-service du profil
/// (nom, prénom, e-mail, téléphone). Volontairement limité à ces champs :
/// le rôle et l'entreprise de rattachement ne sont modifiables que par un
/// Admin Entreprise / Super Admin (voir UtilisateursScreen), jamais par la
/// personne elle-même — voir ModifierProfilRequest côté backend. Pas de
/// changement de photo : cette fonctionnalité n'existe pas côté backend
/// (contrairement à la maquette de référence), donc l'avatar reste en
/// lecture seule ici plutôt que d'exposer un bouton qui ne ferait rien.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomController;
  late final TextEditingController _prenomController;
  late final TextEditingController _emailController;
  late final TextEditingController _telephoneController;
  bool _chargement = false;

  @override
  void initState() {
    super.initState();
    final user = ApiService.utilisateurCourant;
    _nomController = TextEditingController(text: user?.nom ?? '');
    _prenomController = TextEditingController(text: user?.prenom ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _telephoneController = TextEditingController(text: user?.telephone ?? '');
  }

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);
    try {
      await ApiService.modifierMonProfil(
        nom: _nomController.text.trim(),
        prenom: _prenomController.text.trim(),
        email: _emailController.text.trim(),
        telephone: _telephoneController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).infoUpdatedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).serverContactError),
          backgroundColor: AppColors.destructive,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  InputDecoration _decoration(IconData icon) =>
      appFieldDecoration().copyWith(prefixIcon: Icon(icon, size: 20, color: AppColors.mutedForeground));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = ApiService.utilisateurCourant;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(
        title: t.editMyInfoTile,
        action: TextButton(
          onPressed: _chargement ? null : _enregistrer,
          style: TextButton.styleFrom(
            backgroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
          child: _chargement
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(t.save, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryForeground)),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Text(
                      user?.initiales ?? '',
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    t.infoVisibleToTeam,
                    textAlign: TextAlign.center,
                    style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground),
                  ),
                ),
                const SizedBox(height: 28),
                AppField(
                  label: t.lastNameLabel,
                  child: TextFormField(
                    controller: _nomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.badge_outlined),
                    validator: (v) => (v == null || v.trim().isEmpty) ? t.nameRequired : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.firstNameLabel,
                  child: TextFormField(
                    controller: _prenomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.emailLabel,
                  child: TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.mail_outline_rounded),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return t.emailRequired;
                      if (!v.contains('@')) return t.invalidEmail;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.phoneLabel,
                  child: TextFormField(
                    controller: _telephoneController,
                    keyboardType: TextInputType.phone,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _enregistrer,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.save),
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
