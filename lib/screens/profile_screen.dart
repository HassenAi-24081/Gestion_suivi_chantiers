import 'package:flutter/material.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../models/entreprise.dart';
import '../models/permissions.dart';
import '../models/utilisateur_detail.dart';
import '../theme/app_theme.dart';
import 'about_screen.dart';
import 'auth/login_screen.dart';
import 'edit_profile_screen.dart';
import 'parametres_screen.dart';
import 'utilisateurs_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _chargement = true;
  String? _erreur;
  UtilisateurDetail? _detail;
  Entreprise? _entreprise;
  Map<String, Indicateur> _indicateursSante = {};

  @override
  void initState() {
    super.initState();
    _charger();
  }

  /// Recharge la fiche depuis le serveur (`GET /api/utilisateurs/moi`) au
  /// lieu de se fier uniquement à [ApiService.utilisateurCourant] mis en
  /// cache à la connexion : si un administrateur affecte cet utilisateur à
  /// un nouveau chantier après sa connexion, l'ancien code ne le verrait
  /// jamais tant que l'utilisateur ne se reconnecte pas. On récupère aussi
  /// les informations de base de l'entreprise de rattachement.
  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final detail = await ApiService.fetchMonProfil();

      Entreprise? entreprise;
      if (detail.utilisateur.entrepriseId != null) {
        entreprise = await ApiService.fetchEntrepriseById(detail.utilisateur.entrepriseId!);
      }

      final indicateurs = <String, Indicateur>{};
      for (final c in detail.chantiersAssignes) {
        try {
          final ind = await ApiService.fetchIndicateurs(c.id);
          indicateurs[c.id] = ind.indicateurSante;
        } catch (_) {
          // Un chantier dont l'indicateur ne peut pas être calculé (ex.
          // aucune tâche) ne doit pas empêcher l'affichage du reste.
        }
      }

      if (!mounted) return;
      setState(() {
        _detail = detail;
        _entreprise = entreprise;
        _indicateursSante = indicateurs;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger le profil.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _detail?.utilisateur ?? ApiService.utilisateurCourant;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mon profil')),
        body: const Center(child: Text('Non connecté.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.orange,
                    child: Text(
                      user.initiales,
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(user.nomComplet, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.orangeLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      user.role.label,
                      style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (_erreur != null)
              Card(
                color: AppColors.statusDangerLight,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.statusDanger, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_erreur!, style: const TextStyle(color: AppColors.statusDanger, fontSize: 12.5)),
                      ),
                      TextButton(onPressed: _charger, child: const Text('Réessayer')),
                    ],
                  ),
                ),
              ),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _infoTile(Icons.mail_outline, 'E-mail', user.email.isEmpty ? '—' : user.email),
                    const Divider(height: 1, indent: 56),
                    _infoTile(Icons.phone_outlined, 'Téléphone', user.telephone.isEmpty ? '—' : user.telephone),
                    const Divider(height: 1, indent: 56),
                    _infoTile(
                      Icons.apartment_outlined,
                      'Chantiers assignés',
                      '${_detail?.chantiersAssignes.length ?? user.chantiersAssignes.length}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: Text('Mon entreprise', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            if (_chargement)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (user.entrepriseId == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Compte de gestion plateforme, non rattaché à une entreprise.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
              )
            else if (_entreprise == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  "Informations de l'entreprise indisponibles pour le moment.",
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      _infoTile(Icons.business_outlined, 'Nom', _entreprise!.nom),
                      const Divider(height: 1, indent: 56),
                      _infoTile(Icons.mail_outline, 'E-mail', _entreprise!.email.isEmpty ? '—' : _entreprise!.email),
                      const Divider(height: 1, indent: 56),
                      _infoTile(
                          Icons.location_on_outlined, 'Adresse', _entreprise!.adresse.isEmpty ? '—' : _entreprise!.adresse),
                      const Divider(height: 1, indent: 56),
                      _infoTile(Icons.phone_outlined, 'Téléphone',
                          _entreprise!.telephone.isEmpty ? '—' : _entreprise!.telephone),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 8),
              child: Text('Mes chantiers', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
            if (_chargement)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if ((_detail?.chantiersAssignes ?? const []).isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Aucun chantier assigné.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
              )
            else
              ..._detail!.chantiersAssignes.map(
                (c) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: (_indicateursSante[c.id] ?? Indicateur.ok).color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(c.nom, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: Text(c.statut.label, style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined, color: AppColors.navy),
                    title: const Text('Modifier mes informations'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final modifie = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                      );
                      if (modifie == true) _charger();
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined, color: AppColors.navy),
                    title: const Text('Préférences de notification'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Préférences à venir.')),
                      );
                    },
                  ),
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined, color: AppColors.navy),
                    title: const Text('Paramètres'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ParametresScreen()),
                    ),
                  ),
                  if (user.can(Permission.entrepriseUtilisateursGerer) ||
                      user.can(Permission.utilisateursGererGlobal)) ...[
                    const Divider(height: 1, indent: 56),
                    ListTile(
                      leading: const Icon(Icons.group_outlined, color: AppColors.navy),
                      title: const Text('Gérer les utilisateurs'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const UtilisateursScreen()),
                      ),
                    ),
                  ],
                  const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded, color: AppColors.navy),
                    title: const Text("À propos de l'application"),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.logout_rounded, color: AppColors.statusDanger),
                label: const Text('Se déconnecter', style: TextStyle(color: AppColors.statusDanger)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.statusDanger)),
                onPressed: () {
                  ApiService.deconnecter();
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.navy),
      title: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}
