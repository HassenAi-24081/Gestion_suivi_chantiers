import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import '../data/local_db.dart';
import '../data/sync_service.dart';
import '../theme/app_theme.dart';

/// Écran "Synchronisation" — détail de l'état de synchro (réseau, dernière
/// synchro, éléments en attente) et historique des dernières opérations de
/// la file d'attente hors ligne, entièrement piloté par [SyncService] et
/// [LocalDb] (§10.4).
class SynchronisationScreen extends StatefulWidget {
  const SynchronisationScreen({super.key});

  @override
  State<SynchronisationScreen> createState() => _SynchronisationScreenState();
}

class _SynchronisationScreenState extends State<SynchronisationScreen> {
  List<ConnectivityResult> _connectivite = const [];
  late Future<List<SyncQueueItem>> _historique;

  @override
  void initState() {
    super.initState();
    _rafraichirConnectivite();
    Connectivity().onConnectivityChanged.listen((r) {
      if (mounted) setState(() => _connectivite = r);
    });
    _historique = LocalDb.instance.historique();
  }

  Future<void> _rafraichirConnectivite() async {
    final r = await Connectivity().checkConnectivity();
    if (mounted) setState(() => _connectivite = r);
  }

  Future<void> _synchroniser() async {
    await SyncService.instance.syncMaintenant();
    if (!mounted) return;
    setState(() => _historique = LocalDb.instance.historique());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Synchronisation terminée.')),
    );
  }

  bool get _connecte =>
      _connectivite.isNotEmpty && _connectivite.any((r) => r != ConnectivityResult.none);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: ValueListenableBuilder<SyncEtat>(
        valueListenable: SyncService.instance.etat,
        builder: (context, etat, _) {
          final enCours = etat.status == SyncStatus.syncing;
          return RefreshIndicator(
            onRefresh: () async {
              await _rafraichirConnectivite();
              setState(() => _historique = LocalDb.instance.historique());
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: etat.status.color.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: enCours
                            ? Padding(
                                padding: const EdgeInsets.all(24),
                                child: CircularProgressIndicator(
                                    strokeWidth: 3, color: etat.status.color),
                              )
                            : Icon(etat.status.icon, color: etat.status.color, size: 38),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _titreStatut(etat.status),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      if (etat.libelleDetail != null) ...[
                        const SizedBox(height: 4),
                        Text(etat.libelleDetail!,
                            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      _infoRow(
                        Icons.wifi_rounded,
                        'État réseau',
                        _connecte ? 'Connecté' : 'Hors ligne',
                        _connecte ? AppColors.statusOk : AppColors.offline,
                      ),
                      const Divider(height: 1, indent: 56),
                      _infoRow(
                        Icons.history_rounded,
                        'Dernière synchro',
                        etat.derniereSynchronisation == null
                            ? 'Jamais'
                            : _formaterHeure(etat.derniereSynchronisation!),
                        null,
                      ),
                      const Divider(height: 1, indent: 56),
                      _infoRow(
                        Icons.pending_actions_rounded,
                        'Données en attente',
                        '${etat.enAttente} élément${etat.enAttente > 1 ? 's' : ''}',
                        etat.enAttente > 0 ? AppColors.orange : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('Synchroniser maintenant'),
                    onPressed: enCours || !_connecte ? null : _synchroniser,
                  ),
                ),
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text('Historique', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                FutureBuilder<List<SyncQueueItem>>(
                  future: _historique,
                  builder: (context, snapshot) {
                    final items = snapshot.data ?? const [];
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      );
                    }
                    if (items.isEmpty) {
                      return const Card(
                        child: ListTile(
                          dense: true,
                          title: Text('Aucune opération locale pour le moment.',
                              style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary)),
                        ),
                      );
                    }
                    return Card(
                      child: Column(
                        children: [
                          for (var i = 0; i < items.length; i++) ...[
                            if (i > 0) const Divider(height: 1, indent: 16),
                            _ligneHistorique(items[i]),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _ligneHistorique(SyncQueueItem item) {
    final statut = switch (item.status) {
      QueueStatus.synced => SyncStatus.synced,
      QueueStatus.syncing => SyncStatus.syncing,
      QueueStatus.error => SyncStatus.error,
      _ => SyncStatus.offline,
    };
    return ListTile(
      dense: true,
      leading: Icon(statut.icon, color: statut.color, size: 18),
      title: Text(_libelleOperation(item), style: const TextStyle(fontSize: 13.5)),
      subtitle: item.status == QueueStatus.error && item.errorMessage != null
          ? Text(item.errorMessage!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: AppColors.statusDanger))
          : null,
      trailing: Text(_formaterHeure(item.updatedAt),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  String _libelleOperation(SyncQueueItem item) {
    final quoi = switch (item.dataType) {
      QueueDataType.report => 'Rapport journalier',
      QueueDataType.photo => 'Photo',
      QueueDataType.progress => 'Avancement de tâche',
      _ => item.dataType,
    };
    final action = switch (item.action) {
      QueueAction.create => 'créé',
      QueueAction.update => 'mis à jour',
      QueueAction.delete => 'supprimé',
      _ => item.action,
    };
    final suffixe = switch (item.status) {
      QueueStatus.synced => '', // "Rapport journalier créé"
      QueueStatus.syncing => ' — envoi…',
      QueueStatus.error => ' — échec, nouvel essai à venir',
      _ => ' — en attente hors ligne',
    };
    return '$quoi $action$suffixe';
  }

  String _titreStatut(SyncStatus status) {
    switch (status) {
      case SyncStatus.offline:
        return 'Hors ligne';
      case SyncStatus.syncing:
        return 'Synchronisation en cours…';
      case SyncStatus.synced:
        return 'Toutes les données sont à jour';
      case SyncStatus.error:
        return 'Échec de synchronisation';
    }
  }

  String _formaterHeure(DateTime d) {
    final maintenant = DateTime.now();
    final memeJour = d.year == maintenant.year && d.month == maintenant.month && d.day == maintenant.day;
    final heure = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return memeJour ? "Aujourd'hui, $heure" : '${d.day}/${d.month}, $heure';
  }

  Widget _infoRow(IconData icon, String label, String value, Color? valueColor) {
    return ListTile(
      leading: Icon(icon, color: AppColors.navy, size: 20),
      title: Text(label, style: const TextStyle(fontSize: 13.5)),
      trailing: Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: valueColor ?? AppColors.textPrimary,
        ),
      ),
    );
  }
}
