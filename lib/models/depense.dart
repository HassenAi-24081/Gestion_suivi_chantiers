/// Statut de validation de la dépense — seules les dépenses "validee" sont
/// comptabilisées dans le budget consommé (règle de gestion §12.3).
enum StatutDepense { enAttente, validee, refusee }

extension StatutDepenseX on StatutDepense {
  String get label {
    switch (this) {
      case StatutDepense.enAttente:
        return 'En attente';
      case StatutDepense.validee:
        return 'Validée';
      case StatutDepense.refusee:
        return 'Refusée';
    }
  }
}

/// Entité Dépense — champs alignés sur le modèle de données (§9.1).
class Depense {
  final String id;
  final String chantierId;
  final String utilisateurId; // auteur de la déclaration
  final String categorie;
  final double montant;
  final DateTime date;
  final String? justificatif; // photo de facture / bon de commande
  final StatutDepense statut;

  const Depense({
    required this.id,
    required this.chantierId,
    required this.utilisateurId,
    required this.categorie,
    required this.montant,
    required this.date,
    this.justificatif,
    this.statut = StatutDepense.validee,
  });

  factory Depense.fromJson(Map<String, dynamic> json) {
    return Depense(
      id: json['id'] as String,
      chantierId: json['chantierId'] as String,
      utilisateurId: json['utilisateurId'] as String,
      categorie: json['categorie'] as String,
      montant: (json['montant'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      justificatif: json['justificatif'] as String?,
      statut: StatutDepense.values.byName(json['statut'] as String),
    );
  }

  Map<String, dynamic> toRequestJson() => {
        'chantierId': chantierId,
        'utilisateurId': utilisateurId,
        'categorie': categorie,
        'montant': montant,
        'date': date.toIso8601String().split('T').first,
        if (justificatif != null) 'justificatif': justificatif,
        'statut': statut.name,
      };
}
