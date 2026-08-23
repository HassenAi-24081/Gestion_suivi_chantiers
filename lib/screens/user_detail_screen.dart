import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/entreprise.dart';
import '../models/tache.dart';
import '../models/utilisateur_detail.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';
import '../widgets/settings_rows.dart';

/// Écran "Fiche utilisateur" — ouvert depuis la page Utilisateurs (Admin
/// Entreprise) en tapant sur un membre de l'équipe. Affiche nom complet,
/// email, téléphone, tâches assignées, chantiers assignés et les
/// informations de base de l'entreprise, via `GET /api/utilisateurs/{id}`
/// (le backend n'autorise cette lecture qu'à l'Admin Entreprise de la même
/// entreprise que la cible, ou au Super Admin — voir
/// UtilisateurService#verifierAccesLecture côté serveur).
///
/// Pas de bouton "Message" comme dans la maquette de référence : il
/// n'existe pas de messagerie interne côté backend.
class UserDetailScreen extends StatefulWidget {
  final String utilisateurId;

  const UserDetailScreen({super.key, required this.utilisateurId});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  bool _chargement = true;
  bool _suppression = false;
  String? _erreur;
  UtilisateurDetail? _detail;
  Entreprise? _entreprise;

  /// Bouton "Supprimer" affiché uniquement pour un Admin Entreprise ou un
  /// Super Admin (seuls rôles autorisés côté serveur, voir
  /// UtilisateurController#supprimer) consultant la fiche d'un AUTRE
  /// utilisateur — jamais sur sa propre fiche, pour éviter qu'un Admin
  /// Entreprise ne se supprime lui-même par erreur depuis cet écran.
  bool get _peutSupprimer {
    final courant = ApiService.utilisateurCourant;
    if (courant == null || courant.id == widget.utilisateurId) return false;
    return courant.role == RoleUtilisateur.adminEntreprise ||
        courant.role == RoleUtilisateur.superAdmin;
  }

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
      final detail = await ApiService.fetchUtilisateurDetailById(widget.utilisateurId);

      Entreprise? entreprise;
      if (detail.utilisateur.entrepriseId != null) {
        try {
          entreprise = await ApiService.fetchEntrepriseById(detail.utilisateur.entrepriseId!);
        } catch (_) {
          // Informations d'entreprise facultatives pour cet écran ; on
          // n'empêche pas l'affichage du reste de la fiche si elles ne
          // peuvent pas être récupérées.
        }
      }

      if (!mounted) return;
      setState(() {
        _detail = detail;
        _entreprise = entreprise;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadUserSheetError;
        _chargement = false;
      });
    }
  }

  Future<void> _confirmerSuppression() async {
    final t = AppLocalizations.of(context);
    final nomComplet = _detail!.utilisateur.nomComplet;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t.deleteUserDialogTitle(nomComplet), style: AppTheme.display(fontSize: 17)),
        content: Text(t.deleteUserDialogMessage, style: AppTheme.sans(fontSize: 13.5)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(t.cancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.deleteUserAction, style: TextStyle(color: AppColors.destructive)),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    setState(() => _suppression = true);
    try {
      await ApiService.supprimerUtilisateur(widget.utilisateurId);
      if (!mounted) return;
      // Retourne à la liste (page Utilisateurs) et lui signale de se
      // rafraîchir, exactement comme après une création (voir
      // UtilisateursScreen._charger appelé via le `true` renvoyé par
      // AddUserScreen).
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.deleteUserSuccessMessage(nomComplet))),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _suppression = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _suppression = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.deleteUserError), backgroundColor: AppColors.destructive),
      );
    }
  }

  Color _tacheStatutColor(TacheStatut statut) {
    switch (statut) {
      case TacheStatut.aFaire:
        return AppColors.mutedForeground;
      case TacheStatut.enCours:
        return AppColors.warning;
      case TacheStatut.terminee:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: ScreenHeader(
        title: _detail?.utilisateur.nomComplet ?? t.userSheetTitle,
        action: (_detail != null && _peutSupprimer)
            ? GestureDetector(
                onTap: _suppression ? null : _confirmerSuppression,
                child: Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                  child: _suppression
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.destructive),
                        )
                      : Icon(LucideIcons.trash2, size: 18, color: AppColors.destructive),
                ),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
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
                : RefreshIndicator(
                    onRefresh: _charger,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                      children: [
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                child: Text(
                                  _detail!.utilisateur.initiales,
                                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(_detail!.utilisateur.nomComplet, style: AppTheme.display(fontSize: 20, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(color: AppColors.brandMuted, borderRadius: BorderRadius.circular(999)),
                                child: Text(
                                  _detail!.utilisateur.role.label,
                                  style: AppTheme.sans(color: AppColors.brand, fontWeight: FontWeight.w600, fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(child: _Stat(label: t.mySitesTitle, value: '${_detail!.chantiersAssignes.length}')),
                            const SizedBox(width: 12),
                            Expanded(child: _Stat(label: t.tasksTitle, value: '${_detail!.tachesAssignees.length}')),
                            const SizedBox(width: 12),
                            Expanded(child: _Stat(label: t.accountStatusLabel, value: _detail!.utilisateur.actif ? t.active : t.inactive)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SettingsSection(
                          title: t.contactSectionTitle,
                          child: Column(
                            children: [
                              LinkRow(
                                icon: Icons.mail_outline,
                                label: t.emailLabel,
                                value: _detail!.utilisateur.email.isEmpty ? '—' : _detail!.utilisateur.email,
                              ),
                              LinkRow(
                                icon: Icons.phone_outlined,
                                label: t.phoneLabel,
                                value: _detail!.utilisateur.telephone.isEmpty ? '—' : _detail!.utilisateur.telephone,
                              ),
                              if (_entreprise != null)
                                LinkRow(icon: Icons.business_outlined, label: t.companyLabel, value: _entreprise!.nom, last: true)
                              else
                                LinkRow(
                                  icon: Icons.circle,
                                  label: t.accountStatusLabel,
                                  value: _detail!.utilisateur.actif ? t.active : t.inactive,
                                  last: true,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(t.assignedSitesCount('${_detail!.chantiersAssignes.length}').toUpperCase(),
                            style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                        const SizedBox(height: 8),
                        if (_detail!.chantiersAssignes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(t.noSiteAssigned, style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground)),
                          )
                        else
                          Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (final c in _detail!.chantiersAssignes)
                                  SettingsRowShell(
                                    last: c == _detail!.chantiersAssignes.last,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: c.statut.chipBackground, borderRadius: BorderRadius.circular(10)),
                                          child: Icon(Icons.apartment_outlined, size: 18, color: c.statut.chipColor),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(c.nom, style: AppTheme.sans(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                              const SizedBox(height: 2),
                                              Text(c.statut.label, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Text(t.assignedTasksCount('${_detail!.tachesAssignees.length}').toUpperCase(),
                            style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                        const SizedBox(height: 8),
                        if (_detail!.tachesAssignees.isEmpty)
                          Text(t.noTaskAssigned, style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground))
                        else
                          Container(
                            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (final tache in _detail!.tachesAssignees)
                                  SettingsRowShell(
                                    last: tache == _detail!.tachesAssignees.last,
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: _tacheStatutColor(tache.statut).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                          child: Icon(Icons.checklist_rounded, size: 18, color: _tacheStatutColor(tache.statut)),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(tache.titre, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                              const SizedBox(height: 2),
                                              Text('${tache.statut.label} · ${tache.chantierNom}', overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
      child: Column(
        children: [
          Text(value, overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}
