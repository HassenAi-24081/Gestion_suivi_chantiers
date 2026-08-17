import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

export 'app_colors.dart';

/// Typography + [ThemeData] for the redesigned app, ported from
/// `buildtrack_mobile`'s design system (Inter for body text, Archivo for
/// headings/numerals) and extended with component theming (buttons,
/// inputs, app bar, bottom nav, chips…) so screens that haven't been
/// individually redesigned yet still render coherently.
class AppTheme {
  AppTheme._();

  /// `--font-sans`: Inter — body text, labels, buttons.
  static TextStyle sans({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    FontStyle? fontStyle,
  }) =>
      GoogleFonts.inter(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? AppColors.foreground,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
        fontStyle: fontStyle,
      );

  /// `--font-display`: Archivo — headings and numerals.
  static TextStyle display({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w800,
    Color? color,
    double? height,
    double letterSpacing = -0.02,
  }) =>
      GoogleFonts.archivo(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color ?? AppColors.foreground,
        height: height,
        letterSpacing: letterSpacing * fontSize,
      );

  static ThemeData get light => _build(
        canvas: AppColors.canvas,
        background: AppColors.background,
        card: AppColors.card,
        foreground: AppColors.foreground,
        mutedForeground: AppColors.mutedForeground,
        secondary: AppColors.secondary,
        border: AppColors.border,
        brand: AppColors.brand,
        brightness: Brightness.light,
      );

  /// Dark variant — not present in the reference design (mobile mock is
  /// light-only). Adapted from the same tokens so the existing
  /// light/dark toggle in Settings keeps working; revisit if/when a dark
  /// mockup is provided.
  static ThemeData get dark => _build(
        canvas: const Color(0xFF000000),
        background: const Color(0xFF000000),
        card: const Color(0xFF0D0D0D),
        foreground: const Color(0xFFF3F3F5),
        mutedForeground: const Color(0xFFA3A3A3),
        secondary: const Color(0xFF141414),
        border: const Color(0xFF232323),
        brand: const Color(0xFF6F86E8),
        brightness: Brightness.dark,
      );

  static ThemeData _build({
    required Color canvas,
    required Color background,
    required Color card,
    required Color foreground,
    required Color mutedForeground,
    required Color secondary,
    required Color border,
    required Color brand,
    required Brightness brightness,
  }) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand,
        brightness: brightness,
        primary: brand,
        surface: background,
        error: AppColors.destructive,
      ),
      scaffoldBackgroundColor: canvas,
      fontFamily: GoogleFonts.inter().fontFamily,
      splashFactory: InkRipple.splashFactory,
    );

    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
      scaffoldBackgroundColor: canvas,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: display(fontSize: 18, color: foreground, height: 1.1),
        toolbarTextStyle: sans(color: foreground),
        iconTheme: IconThemeData(color: foreground),
        systemOverlayStyle: null,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: border),
        ),
        margin: const EdgeInsets.only(bottom: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: secondary,
        selectedColor: AppColors.brandMuted,
        labelStyle: sans(fontSize: 12, fontWeight: FontWeight.w600, color: foreground),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          side: BorderSide.none,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.primaryForeground,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
          elevation: 0,
          textStyle: sans(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          backgroundColor: background,
          side: BorderSide(color: border, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
          textStyle: sans(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand,
          textStyle: sans(fontWeight: FontWeight.w700, fontSize: 12.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: secondary,
        labelStyle: sans(color: mutedForeground, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        floatingLabelStyle: sans(color: brand, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.3),
        hintStyle: sans(color: mutedForeground, fontSize: 14),
        prefixIconColor: mutedForeground,
        suffixIconColor: mutedForeground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: brand, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: AppColors.destructive, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: AppColors.destructive, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: background,
        selectedItemColor: brand,
        unselectedItemColor: mutedForeground,
        selectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? brand : border,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: mutedForeground,
        labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(AppColors.radiusPill),
          color: brand,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: brand,
        linearTrackColor: border,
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

  /// Couleur du chip selon la maquette (brand/warning/destructive/success).
  Color get chipColor {
    switch (this) {
      case ChantierStatut.planifie:
        return AppColors.mutedForeground;
      case ChantierStatut.enCours:
        return AppColors.brand;
      case ChantierStatut.suspendu:
        return AppColors.destructive;
      case ChantierStatut.termine:
        return AppColors.success;
    }
  }

  Color get chipBackground {
    switch (this) {
      case ChantierStatut.planifie:
        return AppColors.secondary;
      case ChantierStatut.enCours:
        return AppColors.brandMuted;
      case ChantierStatut.suspendu:
        return AppColors.destructiveMuted;
      case ChantierStatut.termine:
        return AppColors.successMuted;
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
        return AppColors.success;
      case Indicateur.vigilance:
        return AppColors.warning;
      case Indicateur.critique:
        return AppColors.destructive;
    }
  }

  Color get lightBackground {
    switch (this) {
      case Indicateur.ok:
        return AppColors.successMuted;
      case Indicateur.vigilance:
        return AppColors.warningMuted;
      case Indicateur.critique:
        return AppColors.destructiveMuted;
    }
  }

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

/// Statut de synchronisation — `error` ajouté pour le mode hors ligne (§10.4).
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
