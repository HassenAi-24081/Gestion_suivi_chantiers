import '../models/chantier.dart';
import '../models/tache.dart';
import '../models/depense.dart';
import '../theme/app_theme.dart';
import '../data/mock_data.dart';

/// Implémentation des règles de gestion du document de conception (§12).
/// Ces fonctions jouent le rôle que jouerait une couche "service" côté
/// Spring Boot : les entités ne stockent que des données brutes, les
/// indicateurs affichés sont recalculés à la demande.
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

  /// §12.1 — Avancement global d'un chantier : moyenne des avancements de
  /// ses tâches, pondérée par la durée de chaque tâche.
  static double avancementReelChantier(String chantierId) {
    final taches = MockData.tachesDuChantier(chantierId);
    return _moyennePondereeParDuree(taches, (t) => t.avancement);
  }

  static double avancementTheoriqueChantier(String chantierId, {DateTime? maintenant}) {
    final taches = MockData.tachesDuChantier(chantierId);
    return _moyennePondereeParDuree(taches, (t) => avancementTheoriqueTache(t, maintenant: maintenant));
  }

  static double _moyennePondereeParDuree(List<Tache> taches, double Function(Tache) valeur) {
    if (taches.isEmpty) return 0;
    double poidsTotal = 0;
    double somme = 0;
    for (final t in taches) {
      final duree = t.dateFin.difference(t.dateDebut).inDays.clamp(1, 1 << 30).toDouble();
      poidsTotal += duree;
      somme += valeur(t) * duree;
    }
    return poidsTotal == 0 ? 0 : somme / poidsTotal;
  }

  /// §12.3 — Budget consommé = somme des dépenses validées du chantier.
  static double budgetRealiseChantier(String chantierId) {
    return MockData.depensesDuChantier(chantierId)
        .where((d) => d.statut == StatutDepense.validee)
        .fold(0.0, (sum, d) => sum + d.montant);
  }

  static double tauxConsommationBudget(Chantier chantier) {
    if (chantier.budget <= 0) return 0;
    return budgetRealiseChantier(chantier.id) / chantier.budget;
  }

  /// §12.2 + §12.3 — Indicateur de santé combiné (retard + budget), utilisé
  /// pour le badge coloré vert / orange / rouge affiché dans l'UI.
  static Indicateur indicateurSante(Chantier chantier, {DateTime? maintenant}) {
    final avancementReel = avancementReelChantier(chantier.id);
    final avancementTheorique = avancementTheoriqueChantier(chantier.id, maintenant: maintenant);
    final ecartAvancement = avancementTheorique - avancementReel;
    final tauxBudget = tauxConsommationBudget(chantier);

    final retardCritique = ecartAvancement > chantier.toleranceRetard * 2;
    final budgetDepasse = tauxBudget > 1.0;
    if (retardCritique || budgetDepasse) return Indicateur.critique;

    final retardVigilance = ecartAvancement > chantier.toleranceRetard;
    final budgetVigilance = tauxBudget > chantier.seuilAlerteBudget;
    if (retardVigilance || budgetVigilance) return Indicateur.vigilance;

    return Indicateur.ok;
  }
}
