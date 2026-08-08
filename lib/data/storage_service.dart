import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Résultat d'un document sélectionné puis téléversé.
class DocumentTeleverse {
  final String url;
  final String nomFichier;

  const DocumentTeleverse({required this.url, required this.nomFichier});
}

/// Sélection et téléversement du document justificatif d'une entreprise
/// vers Firebase Storage — même convention que les photos de chantier
/// (voir PhotoChantier#url) : seule l'URL est ensuite envoyée au backend
/// (Entreprise#documentJustificatifUrl), le fichier lui-même ne transite
/// jamais par l'API Spring Boot.
class StorageService {
  StorageService._();

  static final supabase = Supabase.instance.client;

  static Future<PlatformFile?> choisirDocument() async {
    final resultat = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      withData: true,
    );
    if (resultat == null || resultat.files.isEmpty) return null;
    return resultat.files.single;
  }

  static Future<DocumentTeleverse> televerserDocumentEntreprise(
      PlatformFile fichier) async {
    final nomHorodate =
        '${DateTime.now().millisecondsSinceEpoch}_${fichier.name}';
    final ref = 'documents/entreprises/$nomHorodate';

    if (fichier.bytes == null) {
      throw StateError('Fichier illisible : ni octets ni chemin disponibles');
    }

    await supabase.storage.from('documents').uploadBinary(ref, fichier.bytes!,
        fileOptions: const FileOptions(cacheControl: '3600', upsert: false));

    final url = supabase.storage.from('documents').getPublicUrl(ref);
    return DocumentTeleverse(url: url, nomFichier: fichier.name);
  }

  // ---------------- Photos de chantier (rapports journaliers) ----------------

  static final ImagePicker _imagePicker = ImagePicker();

  /// Ouvre l'appareil photo du terminal et retourne le cliché pris, ou
  /// `null` si l'utilisateur annule.
  static Future<XFile?> prendrePhoto() {
    return _imagePicker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1920,
      imageQuality: 85,
    );
  }

  /// Ouvre la galerie du téléphone et retourne la photo sélectionnée, ou
  /// `null` si l'utilisateur annule.
  static Future<XFile?> choisirPhotoGalerie() {
    return _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 85,
    );
  }

  /// Téléverse une photo de chantier (prise à l'appareil ou choisie dans la
  /// galerie) vers le bucket Supabase `photos` et retourne son URL publique.
  /// Seule cette URL est ensuite envoyée au backend Spring Boot (voir
  /// PhotoChantier#url / PhotoRequest) : le fichier lui-même ne transite
  /// jamais par l'API.
  static Future<String> televerserPhotoChantier(
    XFile fichier, {
    required String chantierId,
  }) async {
    final Uint8List octets = await fichier.readAsBytes();
    final nomHorodate =
        '${DateTime.now().millisecondsSinceEpoch}_${fichier.name}';
    final ref = 'chantiers/$chantierId/$nomHorodate';

    await supabase.storage.from('photos').uploadBinary(
          ref,
          octets,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    return supabase.storage.from('photos').getPublicUrl(ref);
  }
}
