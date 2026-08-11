import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/photo_chantier.dart';
import '../models/rapport_journalier.dart';
import '../models/tache.dart';
import '../theme/app_theme.dart';
import 'local_db.dart';
import 'mock_data.dart';
import 'network_utils.dart';
import 'storage_service.dart';
import 'sync_service.dart';

/// Résultat de la capture d'une photo pendant la saisie d'un rapport :
/// soit elle a été téléversée immédiatement sur Supabase Storage (`url`
/// renseignée), soit le réseau était indisponible et seul un exemplaire
/// local persistant a pu être conservé (`cheminLocal` renseigné — le
/// téléversement sera fait plus tard par [SyncService] au retour du
/// réseau, voir §10.3 étape 5).
typedef PhotoCapturee = ({String? url, String? cheminLocal});

/// Point d'entrée unique pour les écrans de saisie terrain (rapport,
/// photos, avancement de tâche). Fait le pont entre l'UI, [ApiService]
/// (réseau) et [LocalDb]/[SyncService] (stockage local + file de
/// synchronisation) — c'est le "Repository" du schéma d'architecture de la
/// spec (§10.5). Toute la logique hors ligne est centralisée ici : les
/// écrans appelants n'ont besoin d'aucune branche `if (hors ligne)`.
class SyncRepository {
  SyncRepository._();

  // ---------------- Rapports journaliers ----------------

  /// Enregistre un rapport (création ou modification). En cas de coupure
  /// réseau, l'opération est déposée dans la file de synchronisation et un
  /// rapport "miroir" (statutSync = hors ligne) est renvoyé immédiatement
  /// pour que l'écran appelant poursuive exactement comme après un succès
  /// réseau — aucune branche supplémentaire nécessaire côté UI.
  static Future<RapportJournalier> envoyerRapport(
    RapportJournalier rapport, {
    required bool modification,
  }) async {
    if (modification && !estIdLocale(rapport.id)) {
      try {
        return await ApiService.mettreAJourRapport(rapport.id, rapport);
      } catch (e) {
        if (!estErreurReseau(e)) rethrow;
        await LocalDb.instance.enqueue(SyncQueueItem(
          id: genererIdLocal(),
          dataType: QueueDataType.report,
          action: QueueAction.update,
          entityId: rapport.id,
          chantierId: rapport.chantierId,
          payload: rapport.toRequestJson(),
          displayJson: rapport.copyWith(statutSync: SyncStatus.offline).toJson(),
          createdAt: DateTime.now(),
          status: QueueStatus.pending,
          updatedAt: DateTime.now(),
        ));
        await SyncService.instance.notifierEcritureLocale();
        return rapport.copyWith(statutSync: SyncStatus.offline);
      }
    }

    if (modification && estIdLocale(rapport.id)) {
      // Le rapport d'origine n'a pas encore été synchronisé : on met à
      // jour sa création en attente en place plutôt que d'empiler une
      // seconde opération (§10.6 "éviter les doublons").
      final enAttente = await LocalDb.instance.findPendingCreate(
        dataType: QueueDataType.report,
        localEntityId: rapport.id,
      );
      if (enAttente != null) {
        await LocalDb.instance.updatePayload(
          enAttente.id,
          payload: rapport.toRequestJson(idClientSync: rapport.id),
          displayJson: rapport.copyWith(statutSync: SyncStatus.offline).toJson(),
        );
        await SyncService.instance.notifierEcritureLocale();
        return rapport.copyWith(statutSync: SyncStatus.offline);
      }
      // Cas limite : la création vient d'être synchronisée entre-temps —
      // on retombe alors sur le chemin de création normal ci-dessous, ce
      // qui créera un doublon détecté et écarté par le serveur si jamais
      // idClientSync coïncide, sinon un nouveau rapport correct.
    }

    final idLocal = estIdLocale(rapport.id) ? rapport.id : genererIdLocal();
    try {
      return await ApiService.creerRapport(rapport, idClientSync: idLocal);
    } catch (e) {
      if (!estErreurReseau(e)) rethrow;
      await LocalDb.instance.enqueue(SyncQueueItem(
        id: idLocal,
        dataType: QueueDataType.report,
        action: QueueAction.create,
        entityId: idLocal,
        chantierId: rapport.chantierId,
        payload: rapport.toRequestJson(idClientSync: idLocal),
        displayJson: rapport.copyWith(id: idLocal, statutSync: SyncStatus.offline).toJson(),
        createdAt: DateTime.now(),
        status: QueueStatus.pending,
        updatedAt: DateTime.now(),
      ));
      await SyncService.instance.notifierEcritureLocale();
      return rapport.copyWith(id: idLocal, statutSync: SyncStatus.offline);
    }
  }

  // ---------------- Photos ----------------

  /// À appeler dès la capture d'une photo (avant même la soumission du
  /// rapport) : tente le téléversement immédiat comme en mode connecté ;
  /// si le réseau est coupé, conserve une copie persistante du fichier
  /// (le cache de l'image picker n'est pas garanti de survivre à un
  /// redémarrage de l'app) et diffère le téléversement.
  static Future<PhotoCapturee> capturerPhoto({
    required XFile fichier,
    required String chantierId,
  }) async {
    try {
      final url = await StorageService.televerserPhotoChantier(fichier, chantierId: chantierId);
      return (url: url, cheminLocal: null);
    } catch (e) {
      if (!estErreurReseau(e)) rethrow;
      final chemin = await _copierVersStockagePersistant(fichier.path);
      return (url: null, cheminLocal: chemin);
    }
  }

  /// À appeler une fois le rapport parent soumis (avec son id — réel ou
  /// encore local, voir [envoyerRapport]) pour chaque photo capturée
  /// pendant la saisie. Ne renvoie rien : la photo apparaîtra dans
  /// `ApiService.fetchPhotosDuChantier` soit tout de suite (créée en
  /// ligne), soit via la fusion des créations locales en attente
  /// (§10.1) tant qu'elle n'est pas synchronisée.
  static Future<void> enregistrerPhoto({
    required PhotoCapturee capture,
    required String chantierId,
    required String rapportId,
    String tacheId = '',
    String tacheNom = '',
    double latitude = 0,
    double longitude = 0,
    List<String> annotations = const [],
  }) async {
    final idLocal = genererIdLocal();
    final photo = PhotoChantier(
      id: idLocal,
      chantierId: chantierId,
      rapportId: rapportId,
      tacheId: tacheId,
      tacheNom: tacheNom,
      url: capture.url ?? 'en-attente-hors-ligne:$idLocal',
      latitude: latitude,
      longitude: longitude,
      horodatage: DateTime.now(),
      annotations: annotations,
    );

    // Chemin direct : photo déjà téléversée ET rapport parent déjà connu
    // du serveur -> on tente un envoi immédiat, sans passer par la file.
    if (capture.url != null && !estIdLocale(rapportId)) {
      try {
        await ApiService.creerPhoto(photo, idClientSync: idLocal);
        return;
      } catch (e) {
        if (!estErreurReseau(e)) rethrow;
        // Réseau perdu entre le téléversement et l'enregistrement : on
        // bascule sur la file ci-dessous, sans reperdre le fichier.
      }
    }

    await LocalDb.instance.enqueue(SyncQueueItem(
      id: idLocal,
      dataType: QueueDataType.photo,
      action: QueueAction.create,
      entityId: idLocal,
      chantierId: chantierId,
      payload: photo.toRequestJson(idClientSync: idLocal),
      displayJson: photo.toJson(),
      extra: capture.cheminLocal != null ? {'localFilePath': capture.cheminLocal} : null,
      createdAt: DateTime.now(),
      status: QueueStatus.pending,
      updatedAt: DateTime.now(),
    ));
    await SyncService.instance.notifierEcritureLocale();
  }

  // ---------------- Avancement (tâches) ----------------

  /// Mise à jour de l'avancement d'une tâche existante. Idempotente côté
  /// serveur (PUT sur l'id réel) : aucune déduplication par idClientSync
  /// n'est nécessaire, un rejeu ne fait que réappliquer la même valeur.
  static Future<Tache> envoyerProgression(String id, Tache tache) async {
    try {
      return await ApiService.mettreAJourTache(id, tache);
    } catch (e) {
      if (!estErreurReseau(e)) rethrow;
      await LocalDb.instance.enqueue(SyncQueueItem(
        id: genererIdLocal(),
        dataType: QueueDataType.progress,
        action: QueueAction.update,
        entityId: id,
        chantierId: tache.chantierId,
        payload: tache.toRequestJson(),
        displayJson: tache.toJson(),
        createdAt: DateTime.now(),
        status: QueueStatus.pending,
        updatedAt: DateTime.now(),
      ));
      await SyncService.instance.notifierEcritureLocale();
      return tache;
    }
  }

  // ---------------- Utilitaires ----------------

  static Future<String> _copierVersStockagePersistant(String cheminSource) async {
    final dir = await getApplicationDocumentsDirectory();
    final dossier = Directory(p.join(dir.path, 'photos_hors_ligne'));
    if (!await dossier.exists()) {
      await dossier.create(recursive: true);
    }
    final nom = '${DateTime.now().microsecondsSinceEpoch}${p.extension(cheminSource)}';
    final destination = p.join(dossier.path, nom);
    await File(cheminSource).copy(destination);
    return destination;
  }
}
