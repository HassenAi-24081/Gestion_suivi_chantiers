import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/entreprise.dart';
import '../models/permissions.dart';
import '../models/utilisateur_detail.dart';
import '../theme/app_theme.dart';
import '../widgets/settings_rows.dart';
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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadProfileError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = _detail?.utilisateur ?? ApiService.utilisateurCourant;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.canvas,
        appBar: AppBar(title: Text(t.myProfileTitle)),
        body: Center(child: Text(t.notConnectedMessage, style: AppTheme.sans(color: AppColors.mutedForeground))),
      );
    }

    final peutGererUtilisateurs = user.can(Permission.entrepriseUtilisateursGerer) ||
        user.can(Permission.utilisateursGererGlobal);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _charger,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Text(t.myProfileTitle, style: AppTheme.display(fontSize: 18)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: Text(
                        user.initiales,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.nomComplet,
                              overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 18)),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.brandMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              user.role.label,
                              style: AppTheme.sans(color: AppColors.brand, fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_erreur != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.destructiveMuted,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: AppColors.destructive, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_erreur!, style: AppTheme.sans(color: AppColors.destructive, fontSize: 12.5)),
                        ),
                        TextButton(onPressed: _charger, child: Text(t.retry)),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SettingsSection(
                  title: t.myProfileTitle,
                  child: Column(
                    children: [
                      LinkRow(icon: LucideIcons.mail, label: t.emailLabel, value: user.email.isEmpty ? '—' : user.email),
                      LinkRow(icon: LucideIcons.phone, label: t.phoneLabel, value: user.telephone.isEmpty ? '—' : user.telephone),
                      LinkRow(
                        icon: LucideIcons.building2,
                        label: t.assignedSitesLabel,
                        value: '${_detail?.chantiersAssignes.length ?? user.chantiersAssignes.length}',
                        last: true,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _chargement
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : user.entrepriseId == null
                        ? SettingsSection(
                            title: t.myCompanyTitle,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(t.platformAccountNoCompany,
                                  style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 12.5)),
                            ),
                          )
                        : _entreprise == null
                            ? SettingsSection(
                                title: t.myCompanyTitle,
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(t.companyInfoUnavailable,
                                      style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 12.5)),
                                ),
                              )
                            : SettingsSection(
                                title: t.myCompanyTitle,
                                child: Column(
                                  children: [
                                    LinkRow(icon: LucideIcons.building, label: t.nameLabel, value: _entreprise!.nom),
                                    LinkRow(
                                        icon: LucideIcons.mail,
                                        label: t.emailLabel,
                                        value: _entreprise!.email.isEmpty ? '—' : _entreprise!.email),
                                    LinkRow(
                                        icon: LucideIcons.mapPin,
                                        label: t.addressLabel,
                                        value: _entreprise!.adresse.isEmpty ? '—' : _entreprise!.adresse),
                                    LinkRow(
                                        icon: LucideIcons.phone,
                                        label: t.phoneLabel,
                                        value: _entreprise!.telephone.isEmpty ? '—' : _entreprise!.telephone,
                                        last: true),
                                  ],
                                ),
                              ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.mySitesTitle.toUpperCase(),
                        style: AppTheme.sans(
                            fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                    const SizedBox(height: 8),
                    if (_chargement)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if ((_detail?.chantiersAssignes ?? []).isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(t.noSiteAssigned, style: AppTheme.sans(color: AppColors.mutedForeground, fontSize: 12.5)),
                      )
                    else
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.card,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          border: Border.all(color: AppColors.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final c in _detail!.chantiersAssignes)
                              SettingsRowShell(
                                last: c == _detail!.chantiersAssignes.last,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: (_indicateursSante[c.id] ?? Indicateur.ok).color,
                                        shape: BoxShape.circle,
                                      ),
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
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      LinkRow(
                        icon: LucideIcons.pencil,
                        label: t.editMyInfoTile,
                        onTap: () async {
                          final modifie = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                          );
                          if (modifie == true) _charger();
                        },
                      ),
                      LinkRow(
                        icon: LucideIcons.bell,
                        label: t.notificationPrefsTile,
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(t.notificationPrefsComingSoon)),
                          );
                        },
                      ),
                      LinkRow(
                        icon: LucideIcons.settings,
                        label: t.settingsTitle,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ParametresScreen()),
                        ),
                      ),
                      if (peutGererUtilisateurs)
                        LinkRow(
                          icon: LucideIcons.users,
                          label: t.manageUsersTile,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const UtilisateursScreen()),
                          ),
                        ),
                      LinkRow(
                        icon: LucideIcons.info,
                        label: t.aboutAppLabel,
                        last: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AboutScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: Icon(LucideIcons.logOut, size: 16, color: AppColors.destructive),
                    label: Text(t.logoutButton, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.destructive)),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.destructiveMuted,
                      side: BorderSide.none,
                    ),
                    onPressed: () {
                      ApiService.deconnecter();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
