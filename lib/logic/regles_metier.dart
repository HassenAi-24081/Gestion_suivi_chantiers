import '../models/chantier.dart';
import '../models/tache.dart';

/// Implémentation des règles de gestion du document de conception (§12)
/// qui s'appliquent à une tâche déjà chargée en mémoire (pas d'appel
/// réseau nécessaire). Les agrégats au niveau chantier (avancement réel,
/// budget consommé, indicateur de santé, courbes en S) sont désormais
/// calculés côté serveur par ChantierService et récupérés via
/// `ApiService.fetchIndicateurs` — voir lib/models/chantier_indicateurs.dart
/// — pour garantir une seule source de vérité entre mobile et backend.
class ReglesMetier {
  /// §12.1 — Avancement théorique d'une tâche : prorata du temps écoulé
  /// entre les dates de début et de fin planifiées.
  static double avancementTheoriqueTache(Tache t, {DateTime? maintenant}) {
    final now = maintenant ?? DateTime.now();
    final dureeTotale = t.dateFin.difference(t.dateDebut).inHours;
    if (dureeTotale <= 0) return 100;
    if (now.isBefore(t.dateDebut)) return 0;
    if (now.isAfter(t.dateFin)) return 100;
    final ecoule = now.difference(t.dateDebut).inHours;
    return ((ecoule / dureeTotale) * 100).clamp(0, 100);
  }

  /// §12.2 — Une tâche est en retard si son avancement réel est inférieur
  /// à son avancement théorique au-delà de la tolérance du chantier.
  static bool tacheEnRetard(Tache t, Chantier chantier, {DateTime? maintenant}) {
    final theorique = avancementTheoriqueTache(t, maintenant: maintenant);
    return (theorique - t.avancement) > chantier.toleranceRetard;
  }

  /// §12.4 — Une tâche ne peut ni commencer avant le début du chantier
  /// parent, ni se terminer après sa fin : ses dates de début et de fin
  /// doivent toutes deux être comprises dans [chantier.dateDebut,
  /// chantier.dateFin] (bornes incluses), en plus de la contrainte déjà
  /// existante dateFin >= dateDebut. Utilisé à la fois pour borner les
  /// sélecteurs de date et pour valider la saisie avant enregistrement
  /// (voir CreerTacheScreen).
  static bool datesTacheValides(
      DateTime dateDebut, DateTime dateFin, Chantier chantier) {
    if (dateFin.isBefore(dateDebut)) return false;
    bool dansPlage(DateTime d) =>
        !d.isBefore(chantier.dateDebut) && !d.isAfter(chantier.dateFin);
    return dansPlage(dateDebut) && dansPlage(dateFin);
  }
}
