import 'entreprise.dart';

/// Miroir de DemandeEntrepriseDto côté Spring Boot (dto/DemandeEntrepriseDto.java).
///
/// Dossier temporaire déposé publiquement lors de l'inscription d'une
/// entreprise (voir EnterpriseRegisterScreen). Réutilise
/// [StatutValidationEntreprise] : mêmes valeurs / mêmes libellés que pour
/// Entreprise, un seul mécanisme de statut dans toute l'app.
class DemandeEntreprise {
  final String id;
  final String nomEntreprise;
  final String adresse;
  final String telephone;
  final String contactEmail;
  final String responsableNom;
  final String responsablePrenom;
  final String responsableNumero;
  final String responsableEmail;
  final String documentJustificatifUrl;
  final String documentJustificatifNom;
  final DateTime dateCreation;
  final StatutValidationEntreprise statutValidation;
  final String? valideParId;
  final DateTime? dateValidation;
  final String? motifRejet;

  const DemandeEntreprise({
    required this.id,
    required this.nomEntreprise,
    this.adresse = '',
    this.telephone = '',
    required this.contactEmail,
    required this.responsableNom,
    this.responsablePrenom = '',
    this.responsableNumero = '',
    required this.responsableEmail,
    required this.documentJustificatifUrl,
    this.documentJustificatifNom = '',
    required this.dateCreation,
    required this.statutValidation,
    this.valideParId,
    this.dateValidation,
    this.motifRejet,
  });

  factory DemandeEntreprise.fromJson(Map<String, dynamic> json) {
    return DemandeEntreprise(
      id: json['id'] as String,
      nomEntreprise: json['nomEntreprise'] as String,
      adresse: json['adresse'] as String? ?? '',
      telephone: json['telephone'] as String? ?? '',
      contactEmail: json['contactEmail'] as String,
      responsableNom: json['responsableNom'] as String,
      responsablePrenom: json['responsablePrenom'] as String? ?? '',
      responsableNumero: json['responsableNumero'] as String? ?? '',
      responsableEmail: json['responsableEmail'] as String,
      documentJustificatifUrl: json['documentJustificatifUrl'] as String,
      documentJustificatifNom: json['documentJustificatifNom'] as String? ?? '',
      dateCreation: DateTime.parse(json['dateCreation'] as String),
      statutValidation: StatutValidationEntrepriseX.fromApi(json['statutValidation'] as String),
      valideParId: json['valideParId'] as String?,
      dateValidation:
          json['dateValidation'] != null ? DateTime.parse(json['dateValidation'] as String) : null,
      motifRejet: json['motifRejet'] as String?,
    );
  }
}
