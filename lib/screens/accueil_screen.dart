import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/permissions.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/chantier_card.dart';
import '../widgets/sync_banner.dart';
import 'chantier_detail_screen.dart';
import 'creer_chantier_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'alertes_screen.dart';

class AccueilScreen extends StatefulWidget {
  const AccueilScreen({super.key});

  @override
  State<AccueilScreen> createState() => _AccueilScreenState();
}

class _AccueilScreenState extends State<AccueilScreen> {
  bool _vueCarte = false;
  int _navIndex = 0;

  bool _chargement = true;
  String? _erreur;
  List<Chantier> _chantiers = [];
  Map<String, ChantierIndicateurs> _indicateurs = {};
  int _alertesNonLues = 0;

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
      final chantiers = await ApiService.fetchChantiers();
      final indicateurs =
          await ApiService.fetchIndicateursPourChantiers(chantiers);
      var alertesNonLues = 0;
      final user = ApiService.utilisateurCourant;
      // Le badge d'alertes est une donnée secondaire : un rôle sans
      // Permission.alertesConsulter (ex. Client) n'y a pas accès côté
      // serveur (403, voir AlerteController). On ne tente donc l'appel que
      // si le rôle en a le droit, et on l'isole dans son propre try/catch
      // pour qu'un échec ici (réseau, etc.) ne fasse jamais échouer tout
      // l'écran d'accueil — sinon la liste des chantiers, elle-même
      // parfaitement accessible, disparaîtrait aussi.
      if (user != null && user.can(Permission.alertesConsulter)) {
        try {
          final alertes =
              await ApiService.fetchAlertesUtilisateur(user.id, nonLues: true);
          alertesNonLues = alertes.length;
        } catch (_) {
          alertesNonLues = 0;
        }
      }
      if (!mounted) return;
      setState(() {
        _chantiers = chantiers;
        _indicateurs = indicateurs;
        _alertesNonLues = alertesNonLues;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException
            ? e.message
            : AppLocalizations.of(context).loadSitesError;
        _chargement = false;
      });
    }
  }

  /// Onglets de la navigation basse, filtrés selon les permissions du rôle
  /// connecté : un onglet dont l'écran dépend d'une permission que le rôle
  /// n'a pas (ex. Client, qui n'a ni Permission.tachesConsulter ni
  /// Permission.alertesConsulter — voir permissions.dart) ne doit pas être
  /// proposé du tout, plutôt que d'amener sur un écran qui échouera
  /// systématiquement avec un 403 côté serveur. "Chantiers" et "Dashboard"
  /// ne reposent que sur Permission.chantiersConsulter, commune à tous les
  /// rôles authentifiés.
  List<_NavTab> _onglets(BuildContext context) {
    final t = AppLocalizations.of(context);
    final user = ApiService.utilisateurCourant;
    return [
      _NavTab(
        icon: LucideIcons.house,
        label: t.sitesTabLabel,
        titre: t.mySitesTitle,
        proprebAppBar: false,
        builder: (_) => _buildAccueil(),
      ),
      // La page Tâches transversale (tous chantiers) a été retirée : les
      // tâches se consultent désormais depuis l'onglet dédié dans le
      // détail de chaque chantier (voir ChantierDetailScreen), filtrées
      // sur ce seul chantier.
      _NavTab(
        icon: LucideIcons.layoutGrid,
        label: t.dashboardTabLabel,
        titre: t.dashboardTabLabel,
        proprebAppBar: false,
        builder: (_) => const DashboardScreen(),
      ),
      // L'icône Alertes, auparavant dans l'AppBar de l'onglet "Chantiers",
      // est désormais son propre onglet de la navigation basse : elle a
      // besoin d'un accès direct au même titre que Chantiers/Dashboard,
      // pas seulement depuis la vue liste. Le badge reprend le compteur
      // de non-lues déjà chargé par _charger().
      if (user.can(Permission.alertesConsulter))
        _NavTab(
          icon: LucideIcons.bell,
          label: t.alertsTabLabel,
          titre: t.alertsTabLabel,
          proprebAppBar: true,
          badge: _alertesNonLues,
          builder: (_) => const AlertesScreen(showBack: false),
        ),
      _NavTab(
        icon: LucideIcons.user,
        label: t.navProfile,
        titre: t.navProfile,
        proprebAppBar: true,
        builder: (_) => const ProfileScreen(),
      )
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final onglets = _onglets(context);
    // Les permissions ne changent pas en cours de session : si l'index
    // courant déborde (ex. juste après une reconnexion sous un autre
    // rôle), on retombe sur le premier onglet plutôt que de planter.
    final index = _navIndex < onglets.length ? _navIndex : 0;
    final onglet = onglets[index];
    final Widget body = onglet.builder(context);

    if (onglet.proprebAppBar) {
      // Alertes et Profil gèrent déjà leur propre AppBar (titre + actions).
      return Scaffold(
        body: body,
        bottomNavigationBar: _buildBottomNav(onglets, index),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(onglet.titre),
        actions: [
          if (index == 0)
            IconButton(
              icon: Icon(_vueCarte ? Icons.list_rounded : Icons.map_outlined),
              tooltip: _vueCarte ? t.listViewTooltip : t.mapViewTooltip,
              onPressed: () => setState(() => _vueCarte = !_vueCarte),
            ),
        ],
      ),
      body: body,
      floatingActionButton: (index == 0 &&
              ApiService.utilisateurCourant.can(Permission.chantiersGerer))
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(t.createSiteButton,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              onPressed: () async {
                final cree = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                      builder: (_) => const CreerChantierScreen()),
                );
                if (cree == true) _charger();
              },
            )
          : null,
      bottomNavigationBar: _buildBottomNav(onglets, index),
    );
  }

  Widget _buildBottomNav(List<_NavTab> onglets, int index) {
    return AppBottomNav(
      currentIndex: index,
      onTap: (i) => setState(() => _navIndex = i),
      items: [
        for (final o in onglets)
          AppBottomNavItem(icon: o.icon, label: o.label, badge: o.badge),
      ],
    );
  }

  Widget _buildAccueil() {
    final t = AppLocalizations.of(context);
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded,
                  size: 40, color: AppColors.mutedForeground),
              const SizedBox(height: 12),
              Text(_erreur!,
                  textAlign: TextAlign.center,
                  style: AppTheme.sans(color: AppColors.mutedForeground)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: Text(t.retry)),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        const LiveSyncBanner(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _charger,
            child: _vueCarte ? _buildCarteFactice() : _buildListe(),
          ),
        ),
      ],
    );
  }

  Widget _buildListe() {
    if (_chantiers.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(
              child: Text(AppLocalizations.of(context).noSiteYet,
                  style: AppTheme.sans(color: AppColors.mutedForeground))),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _chantiers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final c = _chantiers[i];
        final indicateurs = _indicateurs[c.id];
        return ChantierCard(
          chantier: c,
          indicateur: indicateurs?.indicateurSante,
          avancement: indicateurs?.avancementReel,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => ChantierDetailScreen(chantierId: c.id)),
          ),
        );
      },
    );
  }

  Widget _buildCarteFactice() {
    // Emplacement pour une vraie carte (Google Maps / flutter_map) branchée
    // plus tard sur les coordonnées GPS de chaque chantier.
    return Stack(
      children: [
        Container(
          color: const Color(0xFFE9EDF3),
          child: CustomPaint(painter: _FakeMapPainter()),
        ),
        ...List.generate(_chantiers.length, (i) {
          final c = _chantiers[i];
          final indicateur =
              _indicateurs[c.id]?.indicateurSante ?? Indicateur.ok;
          final positions = [
            const Offset(0.3, 0.3),
            const Offset(0.6, 0.45),
            const Offset(0.45, 0.65),
            const Offset(0.72, 0.25),
          ];
          final pos = positions[i % positions.length];
          return Align(
            alignment: Alignment(pos.dx * 2 - 1, pos.dy * 2 - 1),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => ChantierDetailScreen(chantierId: c.id)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, color: indicateur.color, size: 36),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4)
                      ],
                    ),
                    child: Text(c.nom,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _FakeMapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD7DEE8)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Description d'un onglet de la navigation basse, incluant la permission
/// implicite qui conditionne sa présence (voir [_AccueilScreenState._onglets]).
class _NavTab {
  final IconData icon;
  final String label;
  final String titre;
  final bool proprebAppBar;
  final WidgetBuilder builder;
  final int? badge;

  const _NavTab({
    required this.icon,
    required this.label,
    required this.titre,
    required this.proprebAppBar,
    required this.builder,
    this.badge,
  });
}
