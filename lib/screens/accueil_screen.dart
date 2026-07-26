import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../logic/regles_metier.dart';
import '../theme/app_theme.dart';
import '../widgets/chantier_card.dart';
import '../widgets/sync_banner.dart';
import 'chantier_detail_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    final chantiers = MockData.chantiers;
    final user = MockData.utilisateurCourant;

    final titres = ['Mes chantiers', 'Tâches', 'Alertes', 'Dashboard'];
    final Widget body = switch (_navIndex) {
      0 => _buildAccueil(chantiers),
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
                  user.initiales,
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    final alertesNonLues = MockData.alertesNonLues().length;
    return BottomNavigationBar(
      currentIndex: _navIndex,
      onTap: (i) => setState(() => _navIndex = i),
      items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Chantiers'),
        const BottomNavigationBarItem(icon: Icon(Icons.checklist_rounded), label: 'Tâches'),
        BottomNavigationBarItem(
          icon: Badge(
            label: Text('$alertesNonLues'),
            isLabelVisible: alertesNonLues > 0,
            backgroundColor: AppColors.statusDanger,
            child: const Icon(Icons.notifications_outlined),
          ),
          label: 'Alertes',
        ),
        const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
      ],
    );
  }

  Widget _buildAccueil(List chantiers) {
    return Column(
      children: [
        const SyncBanner(status: SyncStatus.synced),
        Expanded(
          child: _vueCarte ? _buildCarteFactice() : _buildListe(chantiers),
        ),
      ],
    );
  }

  Widget _buildListe(List chantiers) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: chantiers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final c = chantiers[i];
        return ChantierCard(
          chantier: c,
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
        ...List.generate(MockData.chantiers.length, (i) {
          final c = MockData.chantiers[i];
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
                  Icon(Icons.location_on, color: ReglesMetier.indicateurSante(c).color, size: 36),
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
