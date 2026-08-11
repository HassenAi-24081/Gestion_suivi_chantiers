import 'package:flutter/material.dart';

/// Palette alignée sur les maquettes officielles BuildTrack (design system
/// Material 3, variables --primary/--secondary/--success/--danger du brief).
class AppColors {
  static const Color navy = Color(0xFF1E3A5F); // --primary
  static const Color navyDark = Color(0xFF132842); // --primary-d
  static const Color navyLight = Color(0xFF2D5480); // --primary-l
  static const Color orange = Color(0xFFF59E0B); // --secondary
  static const Color orangeLight = Color(0xFFFEF3C7); // --secondary-l

  static const Color background = Color(0xFFFFFFFF); // --bg (fond des écrans)
  static const Color surface = Color(0xFFF7F8FA); // --surface (champs, onglets)
  static const Color textPrimary = Color(0xFF1A2233); // --text
  static const Color textSecondary = Color(0xFF6B7280); // --muted
  static const Color divider = Color(0xFFE7E9EC); // --border

  static const Color statusOk = Color(0xFF22C55E); // --success
  static const Color statusOkLight = Color(0xFFDCFCE7); // --success-l
  static const Color statusWarning = Color(0xFFF59E0B); // --secondary (chip warning)
  static const Color statusWarningLight = Color(0xFFFEF3C7); // --secondary-l
  static const Color statusDanger = Color(0xFFEF4444); // --danger
  static const Color statusDangerLight = Color(0xFFFEE2E2); // --danger-l

  static const Color offline = Color(0xFF6B7280);
  static const Color syncing = Color(0xFFF59E0B);
  static const Color synced = Color(0xFF22C55E);
  static const Color syncError = Color(0xFFEF4444);

  // Radii du design system (--r-lg / --r-md)
  static const double radiusLg = 16;
  static const double radiusMd = 12;
  static const double radiusPill = 100;
}

/// Palette du thème sombre — mêmes rôles que [AppColors] (fond, surface,
/// texte, bordures) mais réservée à la construction de [AppTheme.dark].
/// Les couleurs de marque/statut (navy, orange, succès/alerte/danger)
/// restent celles d'[AppColors] : suffisamment contrastées sur fond sombre
/// pour ne pas avoir besoin de variante dédiée.
class _AppColorsDark {
  _AppColorsDark._();

  static const Color background = Color(0xFF10182A); // fond des écrans
  static const Color surface = Color(0xFF1B2438); // cartes, champs, onglets
  static const Color surfaceRaised = Color(0xFF232E46); // app bar, éléments élevés
  static const Color textPrimary = Color(0xFFE6E9F0);
  static const Color textSecondary = Color(0xFF9AA5BA);
  static const Color divider = Color(0xFF2C3650);
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        secondary: AppColors.orange,
        surface: AppColors.background,
        error: AppColors.statusDanger,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Roboto',
      splashFactory: InkRipple.splashFactory,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        toolbarTextStyle: TextStyle(color: Colors.white),
        iconTheme: IconThemeData(color: Colors.white),
        systemOverlayStyle: null,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: AppColors.background,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
          side: const BorderSide(color: AppColors.divider),
        ),
        margin: const EdgeInsets.only(bottom: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.orangeLight,
        labelStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          side: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.navy.withValues(alpha: 0.4),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusPill),
          ),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          backgroundColor: AppColors.background,
          side: const BorderSide(color: AppColors.navy, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusPill),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        labelStyle: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppColors.navy,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        hintStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.divider, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.divider, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.navy, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.statusDanger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.statusDanger, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.background,
        selectedItemColor: AppColors.navy,
        unselectedItemColor: AppColors.textSecondary,
        selectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider, thickness: 1, space: 1),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Colors.white : Colors.white,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? AppColors.navy : AppColors.divider,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          color: AppColors.navy,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.navy,
        linearTrackColor: AppColors.divider,
      ),
    );
  }

  /// Thème sombre — même structure que [light] (mêmes composants
  /// stylisés), avec la palette [_AppColorsDark] pour fonds/surfaces/texte.
  /// Voir ThemeController pour l'activation depuis l'écran Paramètres.
  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        brightness: Brightness.dark,
        primary: AppColors.orange,
        secondary: AppColors.orange,
        surface: _AppColorsDark.surface,
        error: AppColors.statusDanger,
      ),
      scaffoldBackgroundColor: _AppColorsDark.background,
      fontFamily: 'Roboto',
      splashFactory: InkRipple.splashFactory,
    );

    return base.copyWith(
      scaffoldBackgroundColor: _AppColorsDark.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: _AppColorsDark.surfaceRaised,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        toolbarTextStyle: TextStyle(color: Colors.white),
        iconTheme: IconThemeData(color: Colors.white),
        systemOverlayStyle: null,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: _AppColorsDark.textPrimary,
        displayColor: _AppColorsDark.textPrimary,
      ),
      cardTheme: CardThemeData(
        color: _AppColorsDark.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusLg),
          side: const BorderSide(color: _AppColorsDark.divider),
        ),
        margin: const EdgeInsets.only(bottom: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: _AppColorsDark.surfaceRaised,
        selectedColor: AppColors.orangeLight,
        labelStyle: const TextStyle(
          color: _AppColorsDark.textPrimary,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          side: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.navyDark,
          disabledBackgroundColor: AppColors.orange.withValues(alpha: 0.35),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusPill),
          ),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          side: const BorderSide(color: _AppColorsDark.divider, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppColors.radiusPill),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.orange,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _AppColorsDark.surface,
        labelStyle: const TextStyle(
          color: _AppColorsDark.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        floatingLabelStyle: const TextStyle(
          color: AppColors.orange,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        hintStyle: const TextStyle(color: _AppColorsDark.textSecondary, fontSize: 14),
        prefixIconColor: _AppColorsDark.textSecondary,
        suffixIconColor: _AppColorsDark.textSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: _AppColorsDark.divider, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: _AppColorsDark.divider, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.orange, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.statusDanger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
          borderSide: const BorderSide(color: AppColors.statusDanger, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: _AppColorsDark.surfaceRaised,
        selectedItemColor: AppColors.orange,
        unselectedItemColor: _AppColorsDark.textSecondary,
        selectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(color: _AppColorsDark.divider, thickness: 1, space: 1),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.orange
              : _AppColorsDark.divider,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: _AppColorsDark.textSecondary,
        labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          color: AppColors.orange,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.orange,
        linearTrackColor: _AppColorsDark.divider,
      ),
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

  /// Couleur du chip (--success / --secondary / --danger) selon la maquette.
  Color get chipColor {
    switch (this) {
      case ChantierStatut.planifie:
        return AppColors.textSecondary;
      case ChantierStatut.enCours:
        return AppColors.statusWarning;
      case ChantierStatut.suspendu:
        return AppColors.statusDanger;
      case ChantierStatut.termine:
        return AppColors.statusOk;
    }
  }

  Color get chipBackground {
    switch (this) {
      case ChantierStatut.planifie:
        return AppColors.surface;
      case ChantierStatut.enCours:
        return AppColors.statusWarningLight;
      case ChantierStatut.suspendu:
        return AppColors.statusDangerLight;
      case ChantierStatut.termine:
        return AppColors.statusOkLight;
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

  /// Fond clair du chip, comme .chip-success / .chip-warning / .chip-danger.
  Color get lightBackground {
    switch (this) {
      case Indicateur.ok:
        return AppColors.statusOkLight;
      case Indicateur.vigilance:
        return AppColors.statusWarningLight;
      case Indicateur.critique:
        return AppColors.statusDangerLight;
    }
  }

  /// Couleur de texte foncée utilisée dans les chips de la maquette
  /// (#15803D / #B45309 / #B91C1C).
  Color get textColor {
    switch (this) {
      case Indicateur.ok:
        return const Color(0xFF15803D);
      case Indicateur.vigilance:
        return const Color(0xFFB45309);
      case Indicateur.critique:
        return const Color(0xFFB91C1C);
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

/// Statut de synchronisation — `error` ajouté pour le mode hors ligne (§10.4) :
/// une opération dont l'envoi au serveur a échoué (après reprise réseau)
/// reste visible distinctement d'un simple "en attente hors connexion".
enum SyncStatus { offline, syncing, synced, error }

extension SyncStatusX on SyncStatus {
  Color get color {
    switch (this) {
      case SyncStatus.offline:
        return AppColors.offline;
      case SyncStatus.syncing:
        return AppColors.syncing;
      case SyncStatus.synced:
        return AppColors.synced;
      case SyncStatus.error:
        return AppColors.syncError;
    }
  }

  IconData get icon {
    switch (this) {
      case SyncStatus.offline:
        return Icons.cloud_off_rounded;
      case SyncStatus.syncing:
        return Icons.sync_rounded;
      case SyncStatus.synced:
        return Icons.cloud_done_rounded;
      case SyncStatus.error:
        return Icons.sync_problem_rounded;
    }
  }
}
