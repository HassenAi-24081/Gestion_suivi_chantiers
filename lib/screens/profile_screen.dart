import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/permissions.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import 'auth/login_screen.dart';
import 'parametres_screen.dart';
import 'utilisateurs_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _chargement = true;
  List<Chantier> _chantiers = [];
  Map<String, ChantierIndicateurs> _indicateurs = {};

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final user = ApiService.utilisateurCourant;
    if (user == null) {
      setState(() => _chargement = false);
      return;
    }
    try {
      final tous = await ApiService.fetchChantiers();
      final chantiers = tous.where((c) => user.chantiersAssignes.contains(c.id)).toList();
      final indicateurs = await ApiService.fetchIndicateursPourChantiers(chantiers);
      if (!mounted) return;
      setState(() {
        _chantiers = chantiers;
        _indicateurs = indicateurs;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.utilisateurCourant;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mon profil')),
        body: const Center(child: Text('Non connecté.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil')),
      body: ListView(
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
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  _infoTile(Icons.mail_outline, 'E-mail', user.email.isEmpty ? '—' : user.email),
                  const Divider(height: 1, indent: 56),
                  _infoTile(Icons.phone_outlined, 'Téléphone', user.telephone.isEmpty ? '—' : user.telephone),
                  const Divider(height: 1, indent: 56),
                  _infoTile(Icons.apartment_outlined, 'Chantiers assignés', '${user.chantiersAssignes.length}'),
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
          else if (_chantiers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('Aucun chantier assigné.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            )
          else
            ..._chantiers.map(
              (c) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: (_indicateurs[c.id]?.indicateurSante ?? Indicateur.ok).color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(c.nom, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: Text(c.adresse, style: const TextStyle(fontSize: 12)),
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
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Édition du profil à venir.')),
                    );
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
