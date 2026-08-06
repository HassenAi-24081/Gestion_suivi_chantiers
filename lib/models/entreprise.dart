/// Miroir de EntrepriseDto côté Spring Boot (dto/EntrepriseDto.java).
enum StatutValidationEntreprise { enAttente, validee, rejetee }

extension StatutValidationEntrepriseX on StatutValidationEntreprise {
  static StatutValidationEntreprise fromApi(String value) {
    switch (value) {
      case 'VALIDEE':
        return StatutValidationEntreprise.validee;
      case 'REJETEE':
        return StatutValidationEntreprise.rejetee;
      case 'EN_ATTENTE':
      default:
        return StatutValidationEntreprise.enAttente;
    }
  }

  String get label {
    switch (this) {
      case StatutValidationEntreprise.validee:
        return 'Validée';
      case StatutValidationEntreprise.rejetee:
        return 'Rejetée';
      case StatutValidationEntreprise.enAttente:
        return 'En attente';
    }
  }
}

class Entreprise {
  final String id;
  final String nom;
  final String adresse;
  final String telephone;
  final String email;
  final DateTime dateCreation;
  final String documentJustificatifUrl;
  final String documentJustificatifNom;
  final DateTime documentSoumisLe;
  final StatutValidationEntreprise statutValidation;
  final String? valideParId;
  final DateTime? dateValidation;
  final String? motifRejet;

  const Entreprise({
    required this.id,
    required this.nom,
    this.adresse = '',
    this.telephone = '',
    this.email = '',
    required this.dateCreation,
    required this.documentJustificatifUrl,
    this.documentJustificatifNom = '',
    required this.documentSoumisLe,
    required this.statutValidation,
    this.valideParId,
    this.dateValidation,
    this.motifRejet,
  });

  factory Entreprise.fromJson(Map<String, dynamic> json) {
    return Entreprise(
      id: json['id'] as String,
      nom: json['nom'] as String,
      adresse: json['adresse'] as String? ?? '',
      telephone: json['telephone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      dateCreation: DateTime.parse(json['dateCreation'] as String),
      documentJustificatifUrl: json['documentJustificatifUrl'] as String,
      documentJustificatifNom: json['documentJustificatifNom'] as String? ?? '',
      documentSoumisLe: DateTime.parse(json['documentSoumisLe'] as String),
      statutValidation: StatutValidationEntrepriseX.fromApi(json['statutValidation'] as String),
      valideParId: json['valideParId'] as String?,
      dateValidation:
          json['dateValidation'] != null ? DateTime.parse(json['dateValidation'] as String) : null,
      motifRejet: json['motifRejet'] as String?,
    );
  }
}
