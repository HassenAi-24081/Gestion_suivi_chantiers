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

  factory PhotoChantier.fromJson(Map<String, dynamic> json) {
    return PhotoChantier(
      id: json['id'] as String,
      chantierId: json['chantierId'] as String,
      rapportId: json['rapportId'] as String? ?? '',
      tacheId: json['tacheId'] as String? ?? '',
      tacheNom: json['tacheNom'] as String? ?? '',
      url: json['url'] as String,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      horodatage: DateTime.parse(json['horodatage'] as String),
      annotations: List<String>.from(json['annotations'] ?? []),
    );
  }

  /// `idClientSync` permet la déduplication côté serveur si cette photo a
  /// déjà été envoyée par la file de synchronisation hors ligne (§10.1),
  /// même principe que RapportJournalier#toRequestJson.
  Map<String, dynamic> toRequestJson({String? idClientSync}) => {
        'chantierId': chantierId,
        'rapportId': rapportId,
        if (tacheId.isNotEmpty) 'tacheId': tacheId,
        'url': url,
        'latitude': latitude,
        'longitude': longitude,
        'annotations': annotations,
        if (idClientSync != null) 'idClientSync': idClientSync,
      };

  /// Représentation complète (symétrique de [fromJson]) — utilisée pour
  /// stocker une copie affichable de cette photo dans la file de
  /// synchronisation hors ligne (§10.2).
  Map<String, dynamic> toJson() => {
        'id': id,
        'chantierId': chantierId,
        'rapportId': rapportId,
        'tacheId': tacheId,
        'tacheNom': tacheNom,
        'url': url,
        'latitude': latitude,
        'longitude': longitude,
        'horodatage': horodatage.toIso8601String(),
        'annotations': annotations,
      };

  PhotoChantier copyWith({String? id, String? rapportId, String? url}) => PhotoChantier(
        id: id ?? this.id,
        chantierId: chantierId,
        rapportId: rapportId ?? this.rapportId,
        tacheId: tacheId,
        tacheNom: tacheNom,
        url: url ?? this.url,
        latitude: latitude,
        longitude: longitude,
        horodatage: horodatage,
        annotations: annotations,
      );

  bool get estAnnotee => annotations.isNotEmpty;
}
