import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/app_form.dart';
import '../widgets/screen_header.dart';
import 'auth/add_user.dart';
import 'user_detail_screen.dart';

/// Écran "Utilisateurs" — annuaire de tous les membres de l'entreprise,
/// tous chantiers confondus. Auparavant seul un onglet "Équipe" existait
/// dans le détail d'un chantier (liste filtrée). Cet écran donne la vue
/// globale, avec recherche, pensée pour les rôles direction/conducteur.
///
/// Pas de badge "actif/hors ligne" comme dans la maquette de référence :
/// le modèle Utilisateur ne suit pas de statut de présence en temps réel.
class UtilisateursScreen extends StatefulWidget {
  const UtilisateursScreen({super.key});

  @override
  State<UtilisateursScreen> createState() => _UtilisateursScreenState();
}

class _UtilisateursScreenState extends State<UtilisateursScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  bool _chargement = true;
  String? _erreur;
  List<Utilisateur> _tous = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final utilisateurs = await ApiService.fetchUtilisateurs();
      if (!mounted) return;
      setState(() {
        _tous = utilisateurs;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadUsersError;
        _chargement = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final tous = _tous;
    final utilisateurs = _query.isEmpty
        ? tous
        : tous
            .where((u) =>
                u.nomComplet.toLowerCase().contains(_query.toLowerCase()) ||
                u.role.label.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: ScreenHeader(
        title: t.usersTitle,
        action: GestureDetector(
          onTap: () async {
            final cree = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const AddUserScreen()),
            );
            if (cree == true) _charger();
          },
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: Icon(LucideIcons.plus, size: 20, color: AppColors.primaryForeground),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.memberCountLabel('${tous.length}'),
                      style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    style: AppTheme.sans(fontSize: 14),
                    decoration: appFieldDecoration(placeholder: t.searchUserHint).copyWith(
                      prefixIcon: Icon(LucideIcons.search, size: 18, color: AppColors.mutedForeground),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _chargement
                  ? const Center(child: CircularProgressIndicator())
                  : _erreur != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
                                const SizedBox(height: 16),
                                ElevatedButton(onPressed: _charger, child: Text(t.retry)),
                              ],
                            ),
                          ),
                        )
                      : utilisateurs.isEmpty
                          ? Center(child: Text(t.noUserFound, style: AppTheme.sans(color: AppColors.mutedForeground)))
                          : RefreshIndicator(
                              onRefresh: _charger,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                                itemCount: utilisateurs.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 10),
                                itemBuilder: (context, i) {
                                  final u = utilisateurs[i];
                                  return InkWell(
                                    onTap: () async {
                                      // UserDetailScreen renvoie `true` si
                                      // l'utilisateur affiché a été
                                      // supprimé (Admin Entreprise / Super
                                      // Admin) — même convention que
                                      // AddUserScreen ci-dessus, pour que la
                                      // liste ne montre pas un compte qui
                                      // n'existe plus.
                                      final supprime = await Navigator.of(context).push<bool>(
                                        MaterialPageRoute(builder: (_) => UserDetailScreen(utilisateurId: u.id)),
                                      );
                                      if (supprime == true) _charger();
                                    },
                                    borderRadius: BorderRadius.circular(AppRadius.xl),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: AppColors.card,
                                        borderRadius: BorderRadius.circular(AppRadius.xl),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(color: AppColors.muted, shape: BoxShape.circle),
                                            child: Text(u.initiales, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(u.nomComplet, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                                                const SizedBox(height: 2),
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(u.role.label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                                    ),
                                                    if (u.telephone.isNotEmpty) ...[
                                                      Text(' · ', style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                                      Icon(LucideIcons.phone, size: 11, color: AppColors.mutedForeground),
                                                      const SizedBox(width: 3),
                                                      Flexible(
                                                        child: Text(u.telephone, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(LucideIcons.chevronRight, size: 16, color: AppColors.mutedForeground),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
