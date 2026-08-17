import 'dart:io';
import 'dart:math';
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
/// vers Firebase Storage — même convention que les documents de chantier
/// (voir PhotoChantier#url) : seule l'URL est ensuite envoyée au backend
/// (Entreprise#documentJustificatifUrl), le fichier lui-même ne transite
/// jamais par l'API Spring Boot.
class StorageService {
  StorageService._();

  static final supabase = Supabase.instance.client;
  static final Random _random = Random();

  /// Construit une clé d'objet sûre pour Supabase Storage à partir du nom
  /// de fichier d'origine.
  ///
  /// Bug corrigé : les deux méthodes de téléversement ci-dessous
  /// utilisaient directement `fichier.name` (ex. `"معاينة.pdf"`) dans le
  /// chemin de stockage Supabase. Or les clés d'objet Supabase Storage ne
  /// supportent pas de façon fiable les caractères hors ASCII : selon les
  /// cas, le téléversement échoue purement et simplement, ou réussit mais
  /// `getPublicUrl()` renvoie une URL contenant ces caractères non
  /// échappés — invalide dès qu'elle est ouverte dans un navigateur ou
  /// réutilisée telle quelle par `Image.network`/`http.get`.
  ///
  /// Le nom d'origine (arabe ou autre) n'est jamais perdu : il continue
  /// d'être transmis séparément pour l'affichage (voir
  /// `DocumentTeleverse.nomFichier`, envoyé au backend comme
  /// `documentJustificatifNom`, simple colonne texte UTF-8 côté Postgres,
  /// jamais utilisée comme chemin de fichier). Seule la clé de stockage
  /// physique sur Supabase est assainie ici.
  static String _cleObjetSure(String nomOriginal) {
    final pointIndex = nomOriginal.lastIndexOf('.');
    final extensionBrute =
        pointIndex >= 0 ? nomOriginal.substring(pointIndex + 1) : '';
    final extension =
        extensionBrute.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toLowerCase();
    final base =
        pointIndex >= 0 ? nomOriginal.substring(0, pointIndex) : nomOriginal;

    final baseSure = base
        .replaceAll(RegExp(r'[^\x00-\x7F]'),
            '') // retire tout caractère non-ASCII (arabe, accents...)
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_{2,}'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');

    final horodatage = DateTime.now().millisecondsSinceEpoch;
    final alea = _random.nextInt(1 << 32).toRadixString(36);
    final suffixe = baseSure.isEmpty ? '' : '_$baseSure';
    return extension.isEmpty
        ? '${horodatage}_$alea$suffixe'
        : '${horodatage}_$alea$suffixe.$extension';
  }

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
    final ref = 'documents/entreprises/${_cleObjetSure(fichier.name)}';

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
    final ref = 'chantiers/$chantierId/${_cleObjetSure(fichier.name)}';

    await supabase.storage.from('documents').uploadBinary(
          ref,
          octets,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    return supabase.storage.from('documents').getPublicUrl(ref);
  }

  /// Variante de [televerserPhotoChantier] à partir d'un chemin de fichier
  /// local plutôt que d'un [XFile] fraîchement capturé — utilisée par
  /// [SyncService] pour téléverser, une fois le réseau revenu, une photo
  /// prise hors ligne et dont seul le fichier local (copié dans le
  /// répertoire de documents de l'app, voir `sync_repository.dart`) a
  /// survécu au redémarrage de l'application.
  static Future<String> televerserPhotoChantierDepuisChemin(
    String chemin, {
    required String chantierId,
  }) async {
    final fichier = File(chemin);
    final Uint8List octets = await fichier.readAsBytes();
    final ref =
        'chantiers/$chantierId/${_cleObjetSure(chemin.split(Platform.pathSeparator).last)}';

    await supabase.storage.from('documents').uploadBinary(
          ref,
          octets,
          fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
        );

    return supabase.storage.from('documents').getPublicUrl(ref);
  }
}
