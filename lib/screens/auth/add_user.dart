import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/utilisateur.dart';
import '../../theme/app_theme.dart';

/// Écran "Ajouter un utilisateur" — anciennement l'écran d'auto-inscription
/// (RegisterScreen). Déplacé et adapté pour être utilisé par un
/// administrateur (Admin Entreprise / Conducteur) depuis UtilisateursScreen,
/// plutôt que par la personne qui crée elle-même son compte.
///
/// Les champs et la logique de création restent ceux de l'inscription
/// d'origine ; seuls l'intitulé, le texte d'introduction, le libellé du
/// bouton et l'ID entreprise (pré-rempli avec celle de l'administrateur
/// connecté) ont été adaptés à ce nouvel usage.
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
  final _motDePasseController = TextEditingController();
  final _confirmationController = TextEditingController();
  late final TextEditingController _entrepriseIdController;
  RoleUtilisateur _role = RoleUtilisateur.chefChantier;
  bool _chargement = false;

  /// Le Super Admin ne peut pas être créé depuis l'app mobile : sa création
  /// est réservée à l'interface d'administration web dédiée. On l'exclut
  /// donc explicitement des choix proposés ici, même si l'énumération
  /// RoleUtilisateur le contient (pour la désérialisation côté API).
  static final List<RoleUtilisateur> _rolesDisponibles = RoleUtilisateur.values
      .where((r) => r != RoleUtilisateur.superAdmin)
      .toList();

  @override
  void initState() {
    super.initState();
    // Pré-remplit avec l'entreprise de l'administrateur connecté : le
    // nouvel utilisateur est créé au sein de la même entreprise.
    _entrepriseIdController = TextEditingController(
      text: ApiService.utilisateurCourant?.entrepriseId ?? '',
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _motDePasseController.dispose();
    _confirmationController.dispose();
    _entrepriseIdController.dispose();
    super.dispose();
  }

  Future<void> _creerUtilisateur() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _chargement = true);
    try {
      await ApiService.register(
        nom: _nomController.text.trim(),
        email: _emailController.text.trim(),
        telephone: _telephoneController.text.trim(),
        motDePasse: _motDePasseController.text,
        role: _role,
        entrepriseId: _entrepriseIdController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Utilisateur créé avec succès.'),
          backgroundColor: AppColors.statusOk,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Impossible de contacter le serveur. Vérifiez votre connexion.'),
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
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Ajouter un utilisateur')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Renseignez les informations du nouveau membre de votre entreprise.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _fieldLabel('Nom complet'),
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.badge_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le nom'
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('E-mail'),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Veuillez saisir un e-mail';
                  }
                  if (!v.contains('@')) return 'E-mail invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel('Téléphone'),
              TextFormField(
                controller: _telephoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le téléphone'
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Rôle'),
              DropdownButtonFormField<RoleUtilisateur>(
                initialValue: _role,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.work_outline_rounded, size: 20)),
                items: _rolesDisponibles
                    .map(
                        (r) => DropdownMenuItem(value: r, child: Text(r.label)))
                    .toList(),
                onChanged: (v) => setState(() => _role = v ?? _role),
              ),
              const SizedBox(height: 16),
              _fieldLabel('ID entreprise'),
              TextFormField(
                controller: _entrepriseIdController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.apartment_outlined, size: 20),
                  helperText: "Pré-rempli avec votre entreprise",
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? "Veuillez saisir l'ID de l'entreprise"
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Mot de passe temporaire'),
              TextFormField(
                controller: _motDePasseController,
                obscureText: true,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Veuillez saisir un mot de passe';
                  }
                  if (v.length < 6) return 'Au moins 6 caractères';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel('Confirmer le mot de passe'),
              TextFormField(
                controller: _confirmationController,
                obscureText: true,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.lock_outline_rounded, size: 20)),
                validator: (v) {
                  if (v != _motDePasseController.text) {
                    return 'Les mots de passe ne correspondent pas';
                  }
                  return null;
                },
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
                      : const Text("Créer l'utilisateur"),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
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
