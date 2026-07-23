/// Entité Photo — champs alignés sur le modèle de données (§9.1).
class PhotoChantier {
  final String id;
  final String chantierId;
  final String rapportId;
  final String tacheId;
  final String tacheNom; // dénormalisé pour l'affichage (évite un lookup à chaque tuile)
  final String url; // placeholder asset/network path
  final double latitude;
  final double longitude;
  final DateTime horodatage;
  final List<String> annotations; // ex. flèches/texte ajoutés avant envoi

  const PhotoChantier({
    required this.id,
    required this.chantierId,
    required this.rapportId,
    required this.tacheId,
    required this.tacheNom,
    required this.url,
    required this.latitude,
    required this.longitude,
    required this.horodatage,
    this.annotations = const [],
  });

  bool get estAnnotee => annotations.isNotEmpty;
}
