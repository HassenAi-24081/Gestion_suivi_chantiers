import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../models/utilisateur.dart';
import '../../theme/app_theme.dart';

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
      .where((r) => r != RoleUtilisateur.superAdmin && r != RoleUtilisateur.adminEntreprise)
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
        const SnackBar(
          content: Text(
              'Utilisateur créé avec succès. Ses identifiants de connexion lui ont été envoyés par e-mail.'),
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
      appBar: AppBar(title: const Text('Ajouter un utilisateur')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Renseignez les informations du nouveau membre de votre entreprise. '
                'Un mot de passe temporaire sera généré automatiquement et envoyé '
                'par e-mail avec ses identifiants de connexion.',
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
                // Un Admin Entreprise ne peut créer des utilisateurs que
                // dans sa propre entreprise (vérifié côté serveur, voir
                // UtilisateurService#creer) : le champ est donc verrouillé
                // pour ce rôle plutôt que de laisser une modification qui
                // échouera systématiquement avec un 403. Seul le Super
                // Admin (qui peut cibler n'importe quelle entreprise) peut
                // le modifier.
                enabled: ApiService.utilisateurCourant?.role == RoleUtilisateur.superAdmin,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.apartment_outlined, size: 20),
                  helperText: ApiService.utilisateurCourant?.role == RoleUtilisateur.superAdmin
                      ? null
                      : "Votre entreprise — ce champ ne peut pas être modifié",
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? "Veuillez saisir l'ID de l'entreprise"
                    : null,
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
