import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/permissions.dart';
import '../theme/app_theme.dart';
import '../widgets/chantier_card.dart';
import '../widgets/sync_banner.dart';
import 'chantier_detail_screen.dart';
import 'creer_chantier_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';
import 'taches_screen.dart';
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
      final indicateurs = await ApiService.fetchIndicateursPourChantiers(chantiers);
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
          final alertes = await ApiService.fetchAlertesUtilisateur(user.id, nonLues: true);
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
        _erreur = e is ApiException ? e.message : 'Impossible de charger vos chantiers.';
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
  List<_NavTab> get _onglets {
    final user = ApiService.utilisateurCourant;
    return [
      _NavTab(
        icon: Icons.home_outlined,
        label: 'Chantiers',
        titre: 'Mes chantiers',
        proprebAppBar: false,
        builder: (_) => _buildAccueil(),
      ),
      if (user.can(Permission.tachesConsulter))
        _NavTab(
          icon: Icons.checklist_rounded,
          label: 'Tâches',
          titre: 'Tâches',
          proprebAppBar: true,
          builder: (_) => const TachesScreen(),
        ),
      if (user.can(Permission.alertesConsulter))
        _NavTab(
          icon: Icons.notifications_outlined,
          label: 'Alertes',
          titre: 'Alertes',
          proprebAppBar: true,
          builder: (_) => const AlertesScreen(),
          badge: _alertesNonLues,
        ),
      _NavTab(
        icon: Icons.dashboard_outlined,
        label: 'Dashboard',
        titre: 'Dashboard',
        proprebAppBar: false,
        builder: (_) => const DashboardScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiService.utilisateurCourant;
    final onglets = _onglets;
    // Les permissions ne changent pas en cours de session : si l'index
    // courant déborde (ex. juste après une reconnexion sous un autre
    // rôle), on retombe sur le premier onglet plutôt que de planter.
    final index = _navIndex < onglets.length ? _navIndex : 0;
    final onglet = onglets[index];
    final Widget body = onglet.builder(context);

    if (onglet.proprebAppBar) {
      // Tâches et Alertes gèrent déjà leur propre AppBar (titre + actions).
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
              tooltip: _vueCarte ? 'Vue liste' : 'Vue carte',
              onPressed: () => setState(() => _vueCarte = !_vueCarte),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16, left: 4),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.orange,
                child: Text(
                  user?.initiales ?? '?',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
      body: body,
      floatingActionButton: (index == 0 && ApiService.utilisateurCourant.can(Permission.chantiersGerer))
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.orange,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Créer un chantier',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              onPressed: () async {
                final cree = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const CreerChantierScreen()),
                );
                if (cree == true) _charger();
              },
            )
          : null,
      bottomNavigationBar: _buildBottomNav(onglets, index),
    );
  }

  Widget _buildBottomNav(List<_NavTab> onglets, int index) {
    return BottomNavigationBar(
      currentIndex: index,
      onTap: (i) => setState(() => _navIndex = i),
      items: [
        for (final o in onglets)
          BottomNavigationBarItem(
            icon: o.badge != null
                ? Badge(
                    label: Text('${o.badge}'),
                    isLabelVisible: o.badge! > 0,
                    backgroundColor: AppColors.statusDanger,
                    child: Icon(o.icon),
                  )
                : Icon(o.icon),
            label: o.label,
          ),
      ],
    );
  }

  Widget _buildAccueil() {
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
              const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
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
        children: const [
          SizedBox(height: 80),
          Center(child: Text('Aucun chantier pour le moment.', style: TextStyle(color: AppColors.textSecondary))),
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
            MaterialPageRoute(builder: (_) => ChantierDetailScreen(chantierId: c.id)),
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
          final indicateur = _indicateurs[c.id]?.indicateurSante ?? Indicateur.ok;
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
                MaterialPageRoute(builder: (_) => ChantierDetailScreen(chantierId: c.id)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, color: indicateur.color, size: 36),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                    ),
                    child: Text(c.nom, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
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
