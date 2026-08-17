import 'package:flutter/material.dart';
import 'theme_controller.dart';

/// Design-system palette — ported 1:1 from `buildtrack_mobile` (the
/// reference redesign). These are the tokens every new/migrated screen
/// should use going forward.
///
/// FIX — mode sombre : ces tokens étaient auparavant des `static const`
/// figés sur les valeurs claires. Résultat : basculer `ThemeController`
/// sur `ThemeMode.dark` changeait bien le `ThemeData` global (voir
/// `AppTheme.dark`), mais les ~500 usages directs de `AppColors.xxx`
/// disséminés dans les écrans/widgets (fonds de Scaffold, texte, bordures,
/// icônes…) restaient bloqués sur leurs couleurs claires — l'app
/// affichait un mélange illisible (fond sombre du thème sous du texte/
/// des cartes toujours blancs).
///
/// Chaque token est maintenant un `static Color get` qui choisit entre
/// une valeur claire et une valeur sombre selon `ThemeController.isDark`.
/// Comme la palette est relue à chaque `build()` (et que
/// `ThemeController.mode` fait déjà repartir un rebuild global depuis la
/// racine — voir `main.dart`), tout l'app se retente correctement dès
/// qu'on bascule le thème, sans avoir à faire passer un `BuildContext`
/// partout.
class AppColors {
  AppColors._();

  static bool get _dark => ThemeController.isDark;

  // Fond quasi-noir partout (Scaffold ET canvas) : la maquette précédente
  // utilisait un gris anthracite (#16171B/#0C0D10) ; ici `background` et
  // `canvas` sont alignés sur un noir quasi pur pour que TOUS les écrans
  // (aussi bien ceux qui passent par `scaffoldBackgroundColor` que les 23
  // écrans qui fixent `Scaffold(backgroundColor: AppColors.background)`
  // explicitement) rendent en noir/quasi-noir, pas en gris.
  static Color get canvas => _dark ? const Color(0xFF000000) : const Color(0xFFF3F3F5);
  static Color get background => _dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
  static Color get foreground => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF0C0D10);

  // Cartes légèrement remontées (#0D0D0D) juste assez pour rester
  // distinguables du fond pur noir, sans casser l'esprit "noir partout".
  static Color get card => _dark ? const Color(0xFF0D0D0D) : const Color(0xFFFFFFFF);
  static Color get cardForeground => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF0C0D10);

  // Boutons pleins (ElevatedButton) : inversés en sombre (clair sur fond
  // sombre) pour garder un bon contraste, plutôt qu'un bouton quasi-noir
  // sur un fond déjà quasi-noir.
  static Color get primary => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF0C0D10);
  static Color get primaryForeground => _dark ? const Color(0xFF0C0D10) : const Color(0xFFFCFCFC);

  static Color get secondary => _dark ? const Color(0xFF141414) : const Color(0xFFF2F3F5);
  static Color get secondaryForeground => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF191B1D);

  static Color get muted => _dark ? const Color(0xFF141414) : const Color(0xFFF2F3F5);
  static Color get mutedForeground => _dark ? const Color(0xFFA3A3A3) : const Color(0xFF6E7278);

  static Color get accent => _dark ? const Color(0xFF141414) : const Color(0xFFF2F3F5);
  static Color get accentForeground => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF191B1D);

  // Indigo brand accent — éclairci en sombre pour rester lisible sur fond
  // noir (même valeur que AppTheme.dark's `brand`).
  static Color get brand => _dark ? const Color(0xFF6F86E8) : const Color(0xFF3458DF);
  static Color get brandForeground => _dark ? const Color(0xFF0C0D10) : const Color(0xFFFCFCFC);
  static Color get brandMuted => _dark ? const Color(0xFF16192B) : const Color(0xFFE7EEFF);

  static Color get success => _dark ? const Color(0xFF4ADE80) : const Color(0xFF259F56);
  static Color get successForeground => _dark ? const Color(0xFF0C2410) : const Color(0xFFFCFCFC);
  static Color get successMuted => _dark ? const Color(0xFF0F1F14) : const Color(0xFFD7F9DE);

  static Color get warning => _dark ? const Color(0xFFF5A623) : const Color(0xFFE68C2C);
  static Color get warningForeground => _dark ? const Color(0xFF3D2104) : const Color(0xFF3D2104);
  static Color get warningMuted => _dark ? const Color(0xFF291D0B) : const Color(0xFFFFEBD1);

  static Color get destructive => _dark ? const Color(0xFFF87171) : const Color(0xFFDF202E);
  static Color get destructiveForeground => _dark ? const Color(0xFF2D0A0C) : const Color(0xFFFCFCFC);
  static Color get destructiveMuted => _dark ? const Color(0xFF260D0E) : const Color(0xFFFFE9E6);

  // Bordures un peu plus claires que le fond noir pour rester visibles
  // (contours de champs/cartes) sans redevenir "grises" à l'œil.
  static Color get border => _dark ? const Color(0xFF232323) : const Color(0xFFE3E5E7);
  static Color get input => _dark ? const Color(0xFF232323) : const Color(0xFFE3E5E7);
  static Color get ring => _dark ? const Color(0xFF6F86E8) : const Color(0xFF3458DF);

  /// Signature indigo gradient (splash, portfolio card, project-detail hero).
  /// Volontairement identique en clair/sombre : utilisé sur des surfaces
  /// déjà pleines couleur (héros/splash), pas sur le fond de l'app.
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFF818CF8)],
    stops: [0.0, 0.55, 1.0],
  );

  // ---------------------------------------------------------------------
  // Sync-status accents — no equivalent in the reference design, kept as
  // distinct dots/icons for the offline-sync banner and lists.
  // ---------------------------------------------------------------------
  static Color get offline => mutedForeground;
  static Color get syncing => warning;
  static Color get synced => success;
  static Color get syncError => destructive;

  // ---------------------------------------------------------------------
  // Legacy aliases — kept so screens not yet migrated to the new design
  // keep compiling/looking coherent. Remove an alias once every screen
  // referencing it has been redesigned to use the token above directly.
  // ---------------------------------------------------------------------
  static Color get navy => primary;
  static Color get navyDark => _dark ? const Color(0xFFF3F3F5) : const Color(0xFF07080A);
  static Color get navyLight => brand;
  static Color get orange => warning;
  static Color get orangeLight => warningMuted;

  static Color get surface => secondary;
  static Color get textPrimary => foreground;
  static Color get textSecondary => mutedForeground;
  static Color get divider => border;

  static Color get statusOk => success;
  static Color get statusOkLight => successMuted;
  static Color get statusWarning => warning;
  static Color get statusWarningLight => warningMuted;
  static Color get statusDanger => destructive;
  static Color get statusDangerLight => destructiveMuted;

  static const double radiusLg = AppRadius.lg;
  static const double radiusMd = AppRadius.md;
  static const double radiusPill = 999;
}

/// Radii ported from the reference design (`--radius: 1rem` / 16px).
class AppRadius {
  AppRadius._();
  static const sm = 12.0;
  static const md = 14.0;
  static const lg = 16.0;
  static const xl = 22.0;
  static const xxl = 28.0;
  static const xxxl = 36.0;
}
