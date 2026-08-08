import 'package:flutter/material.dart';

/// Contrôleur global du thème clair/sombre.
///
/// Volontairement simple (un `ValueNotifier` statique) plutôt qu'un
/// package de gestion d'état : c'est la seule préférence globale de
/// l'application pour l'instant. `MaterialApp` (voir main.dart) écoute ce
/// notifier via `ValueListenableBuilder` et reconstruit son `themeMode` en
/// conséquence.
///
/// Persistance : gardée en mémoire pour la session en cours. Ce projet
/// n'a pas de dépendance de stockage clé-valeur local (type
/// shared_preferences) ; en ajouter une permettrait de mémoriser le choix
/// entre deux lancements de l'application sans changer l'API de ce
/// contrôleur (lire la valeur sauvegardée dans `main()` avant `runApp`,
/// et l'écrire dans [toggle]/[setThemeMode]).
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier(ThemeMode.light);

  static bool get isDark => mode.value == ThemeMode.dark;

  static void toggle(bool sombre) {
    mode.value = sombre ? ThemeMode.dark : ThemeMode.light;
  }

  static void setThemeMode(ThemeMode nouveauMode) {
    mode.value = nouveauMode;
  }
}
