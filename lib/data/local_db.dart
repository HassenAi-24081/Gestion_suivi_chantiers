import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// États possibles d'un élément de la file de synchronisation (§10.2).
class QueueStatus {
  QueueStatus._();
  static const pending = 'PENDING';
  static const syncing = 'SYNCING';
  static const synced = 'SYNCED';
  static const error = 'ERROR';
}

/// Types de données synchronisables (§10.2) et actions possibles.
class QueueDataType {
  QueueDataType._();
  static const report = 'report';
  static const photo = 'photo';
  static const progress = 'progress';
}

class QueueAction {
  QueueAction._();
  static const create = 'CREATE';
  static const update = 'UPDATE';
  static const delete = 'DELETE';
}

/// Un élément de la file d'attente hors ligne. `payload` est le corps de
/// requête (JSON) tel qu'attendu par l'API Spring Boot pour rejouer
/// l'opération ; `displayJson` (optionnel) est une représentation complète
/// de l'entité (avec id local, statutSync…) utilisée pour l'afficher dans
/// les listes avant même que la synchronisation n'ait eu lieu ; `extra`
/// transporte des informations propres au traitement (ex. chemin du
/// fichier photo local à téléverser).
class SyncQueueItem {
  final String id;
  final String dataType;
  final String action;
  final String? entityId;
  final String? chantierId;
  final Map<String, dynamic> payload;
  final Map<String, dynamic>? displayJson;
  final Map<String, dynamic>? extra;
  final DateTime createdAt;
  final String status;
  final int retryCount;
  final String? errorMessage;
  final DateTime updatedAt;

  const SyncQueueItem({
    required this.id,
    required this.dataType,
    required this.action,
    this.entityId,
    this.chantierId,
    required this.payload,
    this.displayJson,
    this.extra,
    required this.createdAt,
    required this.status,
    this.retryCount = 0,
    this.errorMessage,
    required this.updatedAt,
  });

  factory SyncQueueItem.fromRow(Map<String, dynamic> row) {
    dynamic decode(String? s) => s == null ? null : json.decode(s);
    return SyncQueueItem(
      id: row['id'] as String,
      dataType: row['data_type'] as String,
      action: row['action'] as String,
      entityId: row['entity_id'] as String?,
      chantierId: row['chantier_id'] as String?,
      payload: Map<String, dynamic>.from(decode(row['payload'] as String) as Map),
      displayJson: (decode(row['display_json'] as String?) as Map?)
          ?.cast<String, dynamic>(),
      extra: (decode(row['extra'] as String?) as Map?)?.cast<String, dynamic>(),
      createdAt: DateTime.parse(row['created_at'] as String),
      status: row['status'] as String,
      retryCount: row['retry_count'] as int? ?? 0,
      errorMessage: row['error_message'] as String?,
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }
}

/// Accès à la base SQLite locale de l'application.
///
/// Deux responsabilités distinctes (voir schéma §10.5) :
/// - `cache` : dernière copie connue des listes/objets renvoyés par l'API,
///   utilisée en lecture quand le réseau est indisponible ;
/// - `sync_queue` : opérations d'écriture effectuées hors connexion et pas
///   encore confirmées par le serveur (voir [SyncService]).
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'suivi_chantiers_offline.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache (
            cache_key TEXT PRIMARY KEY,
            json_body TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE sync_queue (
            id TEXT PRIMARY KEY,
            data_type TEXT NOT NULL,
            action TEXT NOT NULL,
            entity_id TEXT,
            chantier_id TEXT,
            payload TEXT NOT NULL,
            display_json TEXT,
            extra TEXT,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            error_message TEXT,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_queue_status ON sync_queue(status)');
        await db.execute('''
          CREATE TABLE id_map (
            local_id TEXT PRIMARY KEY,
            server_id TEXT NOT NULL
          )
        ''');
      },
    );
  }

  // ---------------- Cache de lecture hors ligne ----------------

  Future<void> cacheSet(String key, String jsonBody) async {
    final db = await database;
    await db.insert(
      'cache',
      {
        'cache_key': key,
        'json_body': jsonBody,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> cacheGet(String key) async {
    final db = await database;
    final rows = await db.query('cache', where: 'cache_key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['json_body'] as String;
  }

  // ---------------- File de synchronisation ----------------

  Future<void> enqueue(SyncQueueItem item) async {
    final db = await database;
    await db.insert('sync_queue', {
      'id': item.id,
      'data_type': item.dataType,
      'action': item.action,
      'entity_id': item.entityId,
      'chantier_id': item.chantierId,
      'payload': json.encode(item.payload),
      'display_json': item.displayJson == null ? null : json.encode(item.displayJson),
      'extra': item.extra == null ? null : json.encode(item.extra),
      'created_at': item.createdAt.toIso8601String(),
      'status': item.status,
      'retry_count': item.retryCount,
      'error_message': item.errorMessage,
      'updated_at': item.updatedAt.toIso8601String(),
    });
  }

  /// Retrouve un CREATE encore en attente pour la même entité locale — sert
  /// à fusionner deux écritures hors ligne successives (ex. modification
  /// d'un rapport pas encore synchronisé) au lieu d'empiler des doublons.
  Future<SyncQueueItem?> findPendingCreate({
    required String dataType,
    required String localEntityId,
  }) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'data_type = ? AND action = ? AND entity_id = ? AND status != ?',
      whereArgs: [dataType, QueueAction.create, localEntityId, QueueStatus.synced],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SyncQueueItem.fromRow(rows.first);
  }

  Future<void> updatePayload(
    String id, {
    required Map<String, dynamic> payload,
    Map<String, dynamic>? displayJson,
  }) async {
    final db = await database;
    await db.update(
      'sync_queue',
      {
        'payload': json.encode(payload),
        if (displayJson != null) 'display_json': json.encode(displayJson),
        'status': QueueStatus.pending,
        'error_message': null,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateStatus(
    String id, {
    required String status,
    String? entityId,
    String? errorMessage,
    int? retryCount,
  }) async {
    final db = await database;
    final values = <String, dynamic>{
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
      'error_message': errorMessage,
    };
    if (entityId != null) values['entity_id'] = entityId;
    if (retryCount != null) values['retry_count'] = retryCount;
    await db.update('sync_queue', values, where: 'id = ?', whereArgs: [id]);
  }

  /// Éléments PENDING ou ERROR (donc retentables), dans l'ordre de création
  /// — l'ordre chronologique garantit qu'un rapport est rejoué avant les
  /// photos qui y font référence, puisqu'il a été mis en file en premier.
  Future<List<SyncQueueItem>> aTraiter() async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'status IN (?, ?)',
      whereArgs: [QueueStatus.pending, QueueStatus.error],
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncQueueItem.fromRow).toList();
  }

  Future<int> compterEnAttente() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS n FROM sync_queue WHERE status IN ('${QueueStatus.pending}', '${QueueStatus.error}')",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<bool> aDesErreurs() async {
    final db = await database;
    final rows = await db.query('sync_queue', where: 'status = ?', whereArgs: [QueueStatus.error], limit: 1);
    return rows.isNotEmpty;
  }

  /// Éléments non-synchronisés concernant un chantier/type donné — utilisé
  /// pour faire apparaître dans les listes les créations faites hors ligne
  /// avant même qu'elles n'aient été confirmées par le serveur.
  Future<List<SyncQueueItem>> enAttentePourChantier({
    required String dataType,
    required String chantierId,
  }) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'data_type = ? AND chantier_id = ? AND status != ?',
      whereArgs: [dataType, chantierId, QueueStatus.synced],
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncQueueItem.fromRow).toList();
  }

  /// Historique des dernières opérations (tout statut confondu) — écran
  /// "Synchronisation".
  Future<List<SyncQueueItem>> historique({int limite = 30}) async {
    final db = await database;
    final rows = await db.query('sync_queue', orderBy: 'updated_at DESC', limit: limite);
    return rows.map(SyncQueueItem.fromRow).toList();
  }

  // ---------------- Correspondance id local -> id serveur ----------------

  Future<void> mapId(String localId, String serverId) async {
    final db = await database;
    await db.insert(
      'id_map',
      {'local_id': localId, 'server_id': serverId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> resolveId(String localId) async {
    final db = await database;
    final rows = await db.query('id_map', where: 'local_id = ?', whereArgs: [localId], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['server_id'] as String;
  }
}

/// Préfixe utilisé pour les identifiants générés côté client tant qu'une
/// entité créée hors ligne n'a pas reçu son id définitif du serveur.
const String kLocalIdPrefix = 'local:';

bool estIdLocale(String id) => id.startsWith(kLocalIdPrefix);

String genererIdLocal() {
  final horodatage = DateTime.now().microsecondsSinceEpoch;
  final alea = (horodatage * 2654435761) & 0xFFFFFFFF; // dispersion simple, évite les collisions en rafale
  return '$kLocalIdPrefix${horodatage.toRadixString(36)}${alea.toRadixString(36)}';
}
