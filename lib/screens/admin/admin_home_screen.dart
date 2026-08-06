import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import 'admin_entreprise_queue_screen.dart';

/// Point d'entrée de l'interface d'administration Super Admin, séparée de
/// l'expérience mobile normale (AccueilScreen). Un Super Admin est
/// redirigé ici après connexion — voir LoginScreen — plutôt que vers le
/// tableau de bord des chantiers, puisque « gérer la plateforme et les
/// entreprises » n'a pas de sens dans le contexte d'une app de terrain.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final utilisateur = ApiService.utilisateurCourant;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              ApiService.deconnecter();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (utilisateur != null)
              Text(
                'Connecté en tant que ${utilisateur.nomComplet} · Super Admin',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
              ),
            const SizedBox(height: 20),
            _CarteAction(
              icon: Icons.apartment_outlined,
              titre: 'Entreprises à valider',
              description: "Vérifier les documents justificatifs et valider ou rejeter les entreprises inscrites.",
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AdminEntrepriseQueueScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarteAction extends StatelessWidget {
  final IconData icon;
  final String titre;
  final String description;
  final VoidCallback onTap;

  const _CarteAction({
    required this.icon,
    required this.titre,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  const SizedBox(height: 3),
                  Text(description,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
