import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'auth/login_screen.dart';

/// Écran de démarrage — affiché brièvement au lancement de l'app pendant
/// l'initialisation (vérification de session, chargement du cache local).
/// N'existait pas : l'app démarrait directement sur l'écran de connexion.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Emplacement pour la vérification d'une session existante (token local)
    // avant de rediriger soit vers l'accueil, soit vers la connexion.
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 3),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.construction_rounded, color: Colors.white, size: 44),
            ),
            const SizedBox(height: 22),
            const Text(
              'Suivi des Chantiers',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Suivi de chantiers en temps réel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13.5),
            ),
            const Spacer(flex: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: i == 0 ? 1 : 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Chargement…',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12.5),
            ),
            const SizedBox(height: 28),
            Text(
              'v1.0.0 · BTP Mauritanie SA',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
