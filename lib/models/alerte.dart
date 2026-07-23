enum TypeAlerte { retard, budget }

extension TypeAlerteX on TypeAlerte {
  String get label {
    switch (this) {
      case TypeAlerte.retard:
        return 'Retard';
      case TypeAlerte.budget:
        return 'Dépassement budget';
    }
  }
}

/// Entité Alerte — champs alignés sur le modèle de données (§9.1).
/// Générée automatiquement (règles §12.2/12.3), notifiée par push à un
/// utilisateur destinataire (conducteur et/ou direction selon le type).
class Alerte {
  final String id;
  final String chantierId;
  final String chantierNom; // dénormalisé pour l'affichage
  final String utilisateurId; // destinataire
  final TypeAlerte type;
  final double seuil;
  final String message;
  final DateTime dateDeclenchement;
  final bool lue;

  const Alerte({
    required this.id,
    required this.chantierId,
    required this.chantierNom,
    required this.utilisateurId,
    required this.type,
    required this.seuil,
    required this.message,
    required this.dateDeclenchement,
    this.lue = false,
  });
}
