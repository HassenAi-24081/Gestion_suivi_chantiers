import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../models/photo_chantier.dart';
import '../models/rapport_journalier.dart';
import '../models/tache.dart';
import '../theme/app_theme.dart';
import 'local_db.dart';
import 'mock_data.dart';
import 'network_utils.dart';
import 'storage_service.dart';

/// État global exposé à l'interface (bandeau de synchronisation, écran
/// "Synchronisation") — voir §10.4.
class SyncEtat {
  final SyncStatus status;
  final int enAttente;
  final int total;
  final int traites;
  final DateTime? derniereSynchronisation;

  const SyncEtat({
    required this.status,
    this.enAttente = 0,
    this.total = 0,
    this.traites = 0,
    this.derniereSynchronisation,
  });

  /// Ligne secondaire du bandeau, ex. "3 / 5 éléments synchronisés" pendant
  /// la synchronisation, ou l'heure de dernière synchro une fois terminée.
  String? get libelleDetail {
    switch (status) {
      case SyncStatus.syncing:
        return total > 0 ? '$traites / $total éléments synchronisés' : null;
      case SyncStatus.synced:
        if (derniereSynchronisation == null) return null;
        final h = derniereSynchronisation!.hour.toString().padLeft(2, '0');
        final m = derniereSynchronisation!.minute.toString().padLeft(2, '0');
        return 'Dernière synchronisation : $h:$m';
      case SyncStatus.error:
        return enAttente > 0 ? '$enAttente élément(s) en attente' : null;
      case SyncStatus.offline:
        return enAttente > 0 ? '$enAttente modification(s) en attente d\'envoi' : null;
    }
  }

  SyncEtat copyWith({
    SyncStatus? status,
    int? enAttente,
    int? total,
    int? traites,
    DateTime? derniereSynchronisation,
  }) =>
      SyncEtat(
        status: status ?? this.status,
        enAttente: enAttente ?? this.enAttente,
        total: total ?? this.total,
        traites: traites ?? this.traites,
        derniereSynchronisation: derniereSynchronisation ?? this.derniereSynchronisation,
      );
}

/// Moteur central de synchronisation hors ligne (§10.3, §10.5 — le
/// "SyncService" dédié demandé dans la spec). Centralise toute la logique
/// de reprise réseau et de rejeu de la file d'attente ; ni l'UI ni les
/// écrans n'implémentent directement de logique de synchronisation, ils se
/// contentent d'écouter [etat] ou d'appeler [syncMaintenant].
class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  final ValueNotifier<SyncEtat> etat =
      ValueNotifier(const SyncEtat(status: SyncStatus.synced));

  StreamSubscription<List<ConnectivityResult>>? _abonnementConnectivite;
  bool _enCoursDeTraitement = false;
  bool _demarre = false;

  /// À appeler une fois au démarrage de l'application (voir main.dart).
  Future<void> demarrer() async {
    if (_demarre) return;
    _demarre = true;

    final resultats = await Connectivity().checkConnectivity();
    await _surChangementConnectivite(resultats);

    _abonnementConnectivite =
        Connectivity().onConnectivityChanged.listen(_surChangementConnectivite);
  }

  void arreter() {
    _abonnementConnectivite?.cancel();
    _demarre = false;
  }

  Future<void> _surChangementConnectivite(List<ConnectivityResult> resultats) async {
    final horsLigneSelonSysteme =
        resultats.isEmpty || resultats.every((r) => r == ConnectivityResult.none);

    if (horsLigneSelonSysteme) {
      etat.value = etat.value.copyWith(status: SyncStatus.offline);
      return;
    }

    // Le système indique une connexion (Wi-Fi/4G) — encore faut-il vérifier
    // que l'API Spring Boot est réellement joignable avant de déclencher
    // quoi que ce soit (§10.3 étape 2).
    final joignable = await serveurJoignable();
    if (!joignable) {
      etat.value = etat.value.copyWith(status: SyncStatus.offline);
      return;
    }

    await syncMaintenant();
  }

  /// Appelé par [SyncRepository] juste après avoir déposé une opération
  /// dans la file, pour que le compteur "en attente" du bandeau se
  /// mette à jour immédiatement même si aucune synchronisation n'est
  /// possible tout de suite.
  Future<void> notifierEcritureLocale() async {
    final n = await LocalDb.instance.compterEnAttente();
    if (etat.value.status == SyncStatus.synced || etat.value.status == SyncStatus.error) {
      // Une écriture locale hors ligne implique qu'on est hors ligne ou
      // qu'un essai réseau vient d'échouer ; on ne repasse pas "synced".
      etat.value = etat.value.copyWith(status: SyncStatus.offline, enAttente: n);
    } else {
      etat.value = etat.value.copyWith(enAttente: n);
    }
  }

  /// Déclenche un passage de la file d'attente. Peut être appelé
  /// manuellement (bouton "Synchroniser maintenant" de l'écran dédié) ou
  /// automatiquement au retour de connexion.
  Future<void> syncMaintenant() async {
    if (_enCoursDeTraitement) return;
    _enCoursDeTraitement = true;
    try {
      final aTraiter = await LocalDb.instance.aTraiter();
      if (aTraiter.isEmpty) {
        etat.value = etat.value.copyWith(
          status: SyncStatus.synced,
          enAttente: 0,
          derniereSynchronisation: DateTime.now(),
        );
        return;
      }

      etat.value = etat.value.copyWith(
        status: SyncStatus.syncing,
        total: aTraiter.length,
        traites: 0,
        enAttente: aTraiter.length,
      );

      var traites = 0;
      for (final item in aTraiter) {
        await LocalDb.instance.updateStatus(item.id, status: QueueStatus.syncing);
        try {
          await _traiter(item);
          await LocalDb.instance.updateStatus(item.id, status: QueueStatus.synced);
        } catch (e) {
          if (e is _DependanceNonResolueException) {
            // Le parent (ex. rapport) n'a pas encore synchronisé pendant ce
            // passage : on laisse l'élément PENDING pour le réessayer au
            // prochain passage, sans compter cela comme une erreur.
            await LocalDb.instance.updateStatus(item.id, status: QueueStatus.pending);
          } else if (estErreurReseau(e)) {
            // Le réseau est retombé en cours de synchronisation : on
            // arrête ce passage, tout le reste reste PENDING pour plus tard.
            await LocalDb.instance.updateStatus(item.id, status: QueueStatus.pending);
            etat.value = etat.value.copyWith(status: SyncStatus.offline);
            return;
          } else {
            await LocalDb.instance.updateStatus(
              item.id,
              status: QueueStatus.error,
              retryCount: item.retryCount + 1,
              errorMessage: e.toString(),
            );
          }
        }
        traites++;
        etat.value = etat.value.copyWith(traites: traites);
      }

      final restants = await LocalDb.instance.compterEnAttente();
      final enErreur = await LocalDb.instance.aDesErreurs();
      etat.value = etat.value.copyWith(
        status: enErreur
            ? SyncStatus.error
            : (restants == 0 ? SyncStatus.synced : SyncStatus.offline),
        enAttente: restants,
        derniereSynchronisation: restants == 0 ? DateTime.now() : etat.value.derniereSynchronisation,
      );
    } finally {
      _enCoursDeTraitement = false;
    }
  }

  Future<void> _traiter(SyncQueueItem item) async {
    switch (item.dataType) {
      case QueueDataType.report:
        await _traiterRapport(item);
        break;
      case QueueDataType.photo:
        await _traiterPhoto(item);
        break;
      case QueueDataType.progress:
        await _traiterProgression(item);
        break;
      default:
        throw StateError('Type de synchronisation inconnu : ${item.dataType}');
    }
  }

  Future<void> _traiterRapport(SyncQueueItem item) async {
    if (item.action == QueueAction.create) {
      final rapport = await ApiService.creerRapport(
        RapportJournalier.fromJson(item.displayJson!),
        idClientSync: item.entityId,
      );
      if (item.entityId != null) {
        await LocalDb.instance.mapId(item.entityId!, rapport.id);
      }
      return;
    }
    if (item.action == QueueAction.update) {
      final rapport = RapportJournalier.fromJson(item.displayJson!);
      await ApiService.mettreAJourRapport(item.entityId!, rapport);
      return;
    }
    throw StateError('Action non gérée pour un rapport : ${item.action}');
  }

  Future<void> _traiterProgression(SyncQueueItem item) async {
    final tache = Tache.fromJson(item.displayJson!);
    await ApiService.mettreAJourTache(item.entityId!, tache);
  }

  Future<void> _traiterPhoto(SyncQueueItem item) async {
    var photo = PhotoChantier.fromJson(item.displayJson!);

    // Résolution de la dépendance : la photo peut référencer le rapport
    // auquel elle est rattachée par son id local tant que celui-ci n'a pas
    // encore été synchronisé (voir SyncRepository.envoyerPhoto).
    if (estIdLocale(photo.rapportId)) {
      final idServeur = await LocalDb.instance.resolveId(photo.rapportId);
      if (idServeur == null) {
        throw _DependanceNonResolueException();
      }
      photo = photo.copyWith(rapportId: idServeur);
    }

    // Téléversement Supabase Storage différé : si la photo a été prise
    // hors ligne, `extra.localFilePath` pointe vers une copie persistante
    // du fichier (voir SyncRepository.envoyerPhoto) qui n'a pas encore été
    // envoyée au stockage distant.
    final cheminLocal = item.extra?['localFilePath'] as String?;
    if (cheminLocal != null) {
      final url = await StorageService.televerserPhotoChantierDepuisChemin(
        cheminLocal,
        chantierId: photo.chantierId,
      );
      photo = photo.copyWith(url: url);
    }

    final resultat = await ApiService.creerPhoto(photo, idClientSync: item.entityId);
    if (item.entityId != null) {
      await LocalDb.instance.mapId(item.entityId!, resultat.id);
    }
  }
}

/// Signale qu'un élément de la file dépend d'un autre pas encore
/// synchronisé (ex. photo rattachée à un rapport encore local) — traité
/// comme un cas normal de "réessayer au prochain passage", pas une erreur.
class _DependanceNonResolueException implements Exception {}
