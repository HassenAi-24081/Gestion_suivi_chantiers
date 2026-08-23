import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../l10n/app_localizations.dart';
import '../../models/utilisateur.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_form.dart';
import '../../widgets/screen_header.dart';

/// Écran "Ajouter un utilisateur" — création d'un membre d'équipe par un
/// Admin Entreprise (ou un Super Admin) via ApiService.creerUtilisateur,
/// une route authentifiée et permission-gated côté serveur (voir
/// UtilisateurController#creer), DISTINCTE de l'auto-inscription publique
/// (ApiService.register / AuthController#inscrire).
///
/// Le mot de passe n'est pas saisi ici : il est généré aléatoirement côté
/// serveur, haché avant d'être stocké, et envoyé par e-mail au nouvel
/// utilisateur avec ses identifiants de connexion — voir
/// UtilisateurService#creer / EmailService#envoyerCreationCompteUtilisateur.
/// Cela garantit aussi que créer un utilisateur ne modifie jamais la
/// session de l'administrateur connecté (pas de jeton renvoyé par cette
/// route, contrairement à /auth/register).
class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _emailController = TextEditingController();
  final _telephoneController = TextEditingController();
  late final TextEditingController _entrepriseIdController;
  RoleUtilisateur _role = RoleUtilisateur.chefChantier;
  bool _chargement = false;

  /// Rôles pouvant être créés depuis cet écran : le Super Admin (réservé à
  /// l'interface d'administration web) et l'Admin Entreprise (attribué
  /// uniquement à la validation d'une demande de création d'entreprise —
  /// voir DemandeEntrepriseService) sont tous deux refusés par le serveur
  /// (UtilisateurService#creer) ; on les exclut donc aussi ici pour ne
  /// jamais proposer un choix qui échouera systématiquement.
  static final List<RoleUtilisateur> _rolesDisponibles = RoleUtilisateur.values
      .where((r) =>
          r != RoleUtilisateur.superAdmin &&
          r != RoleUtilisateur.adminEntreprise)
      .toList();

  @override
  void initState() {
    super.initState();
    // Pré-remplit avec l'entreprise de l'administrateur connecté : le
    // nouvel utilisateur est créé au sein de la même entreprise. Un Admin
    // Entreprise ne peut de toute façon pas cibler une autre entreprise
    // (vérifié côté serveur, voir UtilisateurService#creer) ; seul le
    // Super Admin le pourrait en modifiant ce champ.
    _entrepriseIdController = TextEditingController(
      text: ApiService.utilisateurCourant?.entrepriseId ?? '',
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _entrepriseIdController.dispose();
    super.dispose();
  }

  Future<void> _creerUtilisateur() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);
    try {
      await ApiService.creerUtilisateur(
        nom: _nomController.text.trim(),
        email: _emailController.text.trim(),
        telephone: _telephoneController.text.trim(),
        role: _role,
        entrepriseId: _entrepriseIdController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).userCreatedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: AppColors.destructive),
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

  bool get _entrepriseIdModifiable =>
      ApiService.utilisateurCourant?.role == RoleUtilisateur.superAdmin;

  InputDecoration _decoration(IconData icon, {String? helperText}) =>
      appFieldDecoration().copyWith(
        prefixIcon: Icon(icon, size: 20, color: AppColors.mutedForeground),
        helperText: helperText,
        helperStyle:
            AppTheme.sans(fontSize: 11.5, color: AppColors.mutedForeground),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.addUserButton),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.addUserIntro,
                    style: AppTheme.sans(
                        fontSize: 13, color: AppColors.mutedForeground)),
                const SizedBox(height: 24),
                AppField(
                  label: t.fullNameLabel,
                  child: TextFormField(
                    controller: _nomController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.badge_outlined),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? t.nameRequired : null,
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
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? t.phoneRequired
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.userRole,
                  child: DropdownButtonFormField<RoleUtilisateur>(
                    initialValue: _role,
                    style: AppTheme.sans(
                        fontSize: 14, color: AppColors.foreground),
                    decoration: _decoration(Icons.work_outline_rounded),
                    items: _rolesDisponibles
                        .map((r) =>
                            DropdownMenuItem(value: r, child: Text(r.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _role = v ?? _role),
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.companyIdLabel,
                  child: TextFormField(
                    controller: _entrepriseIdController,
                    keyboardType: TextInputType.number,
                    style: AppTheme.sans(fontSize: 14),
                    // Un Admin Entreprise ne peut créer des utilisateurs
                    // que dans sa propre entreprise (vérifié côté
                    // serveur, voir UtilisateurService#creer) : le champ
                    // est donc verrouillé pour ce rôle plutôt que de
                    // laisser une modification qui échouera
                    // systématiquement avec un 403. Seul le Super Admin
                    // (qui peut cibler n'importe quelle entreprise) peut
                    // le modifier.
                    enabled: _entrepriseIdModifiable,
                    decoration: _decoration(
                      Icons.apartment_outlined,
                      helperText: _entrepriseIdModifiable
                          ? null
                          : t.companyIdHelperText,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? t.companyIdRequired
                        : null,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _creerUtilisateur,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.createUserButton),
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
