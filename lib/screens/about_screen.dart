import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'terms_screen.dart';

/// Écran "À propos de l'application" — identité de l'app, version et
/// crédits. Accessible depuis Profil et Paramètres.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('À propos de l\'application')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.foundation_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 14),
                const Text('BuildTrack', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Version $_version', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Notre mission', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                  SizedBox(height: 8),
                  Text(
                    "BuildTrack aide les entreprises du BTP à suivre leurs chantiers au quotidien : "
                    "avancement des tâches, rapports journaliers, photos, dépenses et alertes, "
                    "accessibles à toute l'équipe depuis le terrain comme depuis le bureau, "
                    "même hors connexion.",
                    style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _feature(Icons.apartment_outlined, 'Suivi de chantiers',
                    'Avancement réel vs théorique, budgets et échéances en un coup d\'œil.'),
                const Divider(height: 1, indent: 56),
                _feature(Icons.checklist_rounded, 'Tâches & équipes',
                    'Planification, affectation et suivi de l\'avancement de chaque tâche.'),
                const Divider(height: 1, indent: 56),
                _feature(Icons.description_outlined, 'Rapports journaliers',
                    'Météo, effectif, incidents et photos, synchronisés automatiquement.'),
                const Divider(height: 1, indent: 56),
                _feature(Icons.notifications_active_outlined, 'Alertes intelligentes',
                    'Retards et dépassements budgétaires détectés automatiquement.'),
                const Divider(height: 1, indent: 56),
                _feature(Icons.cloud_off_outlined, 'Mode hors ligne',
                    'Continuez à travailler sur le terrain, la synchronisation se fait dès le retour du réseau.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.description_outlined, color: AppColors.navy),
                  title: const Text("Conditions d'utilisation"),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TermsScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              '© BuildTrack — Tous droits réservés.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _feature(IconData icon, String titre, String description) {
    return ListTile(
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppColors.navy),
      ),
      title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
      subtitle: Text(description, style: const TextStyle(fontSize: 12, height: 1.35)),
    );
  }
}
