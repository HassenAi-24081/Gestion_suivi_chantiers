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
      if (user != null) {
        final alertes = await ApiService.fetchAlertesUtilisateur(user.id, nonLues: true);
        alertesNonLues = alertes.length;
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

  @override
  Widget build(BuildContext context) {
    final user = ApiService.utilisateurCourant;

    final titres = ['Mes chantiers', 'Tâches', 'Alertes', 'Dashboard'];
    final Widget body = switch (_navIndex) {
      0 => _buildAccueil(),
      1 => const TachesScreen(),
      2 => const AlertesScreen(),
      _ => const DashboardScreen(),
    };
    final estEcranAvecPropreAppBar = _navIndex == 1 || _navIndex == 2;

    if (estEcranAvecPropreAppBar) {
      // Tâches et Alertes gèrent déjà leur propre AppBar (titre + actions).
      return Scaffold(
        body: body,
        bottomNavigationBar: _buildBottomNav(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(titres[_navIndex]),
        actions: [
          if (_navIndex == 0)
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
      floatingActionButton: (_navIndex == 0 && ApiService.utilisateurCourant.can(Permission.chantiersGerer))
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
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _navIndex,
      onTap: (i) => setState(() => _navIndex = i),
      items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Chantiers'),
        const BottomNavigationBarItem(icon: Icon(Icons.checklist_rounded), label: 'Tâches'),
        BottomNavigationBarItem(
          icon: Badge(
            label: Text('$_alertesNonLues'),
            isLabelVisible: _alertesNonLues > 0,
            backgroundColor: AppColors.statusDanger,
            child: const Icon(Icons.notifications_outlined),
          ),
          label: 'Alertes',
        ),
        const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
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
        const SyncBanner(status: SyncStatus.synced),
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
