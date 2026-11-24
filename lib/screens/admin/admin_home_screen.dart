import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data/mock_data.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../widgets/settings_rows.dart';
import '../auth/login_screen.dart';
import 'admin_entreprise_queue_screen.dart';

const _adminGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1E1B4B), Color(0xFF4338CA), Color(0xFF6366F1)],
  stops: [0.0, 0.6, 1.0],
);

/// Point d'entrée de l'interface d'administration Super Admin, séparée de
/// l'expérience mobile normale (AccueilScreen). Un Super Admin est
/// redirigé ici après connexion — voir LoginScreen — plutôt que vers le
/// tableau de bord des chantiers, puisque « gérer la plateforme et les
/// entreprises » n'a pas de sens dans le contexte d'une app de terrain.
///
/// À la différence de la maquette de référence, il n'y a volontairement
/// pas de bloc "santé de la plateforme" (organisations/sites/utilisateurs
/// actifs) : ces agrégats globaux n'existent pas côté backend — seule la
/// file d'attente des demandes d'entreprise est un vrai outil
/// d'administration aujourd'hui.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  bool _chargement = true;
  int _enAttente = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final demandes = await ApiService.fetchDemandesEntrepriseEnAttente();
      if (!mounted) return;
      setState(() {
        _enAttente = demandes.length;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final utilisateur = ApiService.utilisateurCourant;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(t.adminTitle, style: AppTheme.display(fontSize: 18)),
        actions: [
          IconButton(
            tooltip: t.navLogout,
            icon: const Icon(LucideIcons.logOut, size: 20),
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
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _charger,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (utilisateur != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      t.connectedAsSuperAdmin(utilisateur.nomComplet),
                      style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(gradient: _adminGradient, borderRadius: BorderRadius.circular(AppRadius.xxxl)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(LucideIcons.activity, size: 16, color: Colors.white.withValues(alpha: 0.8)),
                          const SizedBox(width: 8),
                          Text(t.adminTitle.toUpperCase(),
                              style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.8), letterSpacing: 1.2)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _chargement
                          ? const SizedBox(
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(
                              '$_enAttente',
                              style: AppTheme.display(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0),
                            ),
                      const SizedBox(height: 4),
                      Text(t.entreprisesToValidateTitle,
                          style: AppTheme.sans(fontSize: 13, color: Colors.white.withValues(alpha: 0.75))),
                    ],
                  ),
                ),
                if (!_chargement && _enAttente > 0) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AdminEntrepriseQueueScreen()),
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.brandMuted,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                        border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: AppColors.brand, borderRadius: BorderRadius.circular(AppRadius.md)),
                            child: Icon(LucideIcons.building, size: 20, color: AppColors.brandForeground),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.entreprisesToValidateTitle, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                                Text(t.entreprisesToValidateDesc, style: AppTheme.sans(fontSize: 12, color: AppColors.brand)),
                              ],
                            ),
                          ),
                          Icon(LucideIcons.arrowRight, size: 16, color: AppColors.brand),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(t.managementSectionLabel.toUpperCase(),
                    style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
                  clipBehavior: Clip.antiAlias,
                  child: MenuRow(
                    icon: LucideIcons.building2,
                    label: t.entreprisesToValidateTitle,
                    sub: t.entreprisesToValidateDesc,
                    badge: _enAttente > 0 ? _enAttente : null,
                    last: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AdminEntrepriseQueueScreen()),
                    ),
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
