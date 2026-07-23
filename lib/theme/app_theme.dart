import 'package:flutter/material.dart';

/// Palette inspirée du secteur BTP : bleu nuit (confiance/structure)
/// + orange chantier (sécurité/action). Statuts avancement en vert/orange/rouge.
class AppColors {
  static const Color navy = Color(0xFF14213D);
  static const Color navyLight = Color(0xFF1F3358);
  static const Color orange = Color(0xFFFF6B35);
  static const Color orangeLight = Color(0xFFFFE8DE);
  static const Color background = Color(0xFFF5F6F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color divider = Color(0xFFE5E7EB);

  static const Color statusOk = Color(0xFF2E9E5B);
  static const Color statusWarning = Color(0xFFE8A93B);
  static const Color statusDanger = Color(0xFFD64545);

  static const Color offline = Color(0xFF9CA3AF);
  static const Color syncing = Color(0xFFE8A93B);
  static const Color synced = Color(0xFF2E9E5B);
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        secondary: AppColors.orange,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Roboto',
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.background,
        selectedColor: AppColors.orangeLight,
        labelStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.divider),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.divider),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.orange, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.orange,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1),
    );
  }
}

/// Statut de cycle de vie du chantier — champ persistant (entité Chantier.statut).
enum ChantierStatut { planifie, enCours, suspendu, termine }

extension ChantierStatutX on ChantierStatut {
  String get label {
    switch (this) {
      case ChantierStatut.planifie:
        return 'Planifié';
      case ChantierStatut.enCours:
        return 'En cours';
      case ChantierStatut.suspendu:
        return 'Suspendu';
      case ChantierStatut.termine:
        return 'Terminé';
    }
  }
}

/// Indicateur de santé — NON persisté, calculé (règles de gestion §12.1/12.2/12.3)
/// à partir de l'avancement réel vs théorique et du taux de consommation du budget.
enum Indicateur { ok, vigilance, critique }

extension IndicateurX on Indicateur {
  Color get color {
    switch (this) {
      case Indicateur.ok:
        return AppColors.statusOk;
      case Indicateur.vigilance:
        return AppColors.statusWarning;
      case Indicateur.critique:
        return AppColors.statusDanger;
    }
  }

  String get label {
    switch (this) {
      case Indicateur.ok:
        return 'Dans les temps';
      case Indicateur.vigilance:
        return 'Vigilance';
      case Indicateur.critique:
        return 'Retard critique';
    }
  }
}

enum SyncStatus { offline, syncing, synced }
