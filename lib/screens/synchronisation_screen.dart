import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/local_db.dart';
import '../data/sync_service.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';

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
      SnackBar(content: Text(AppLocalizations.of(context).syncCompleteMessage)),
    );
  }

  bool get _connecte =>
      _connectivite.isNotEmpty && _connectivite.any((r) => r != ConnectivityResult.none);

  String _formaterHeure(AppLocalizations t, DateTime d) {
    final maintenant = DateTime.now();
    final memeJour = d.year == maintenant.year && d.month == maintenant.month && d.day == maintenant.day;
    final heure = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return memeJour ? t.todayAt(heure) : '${d.day}/${d.month}, $heure';
  }

  String _libelleOperation(AppLocalizations t, SyncQueueItem item) {
    final quoi = switch (item.dataType) {
      QueueDataType.report => t.reportOperationLabel,
      QueueDataType.photo => t.photoOperationLabel,
      QueueDataType.progress => t.taskProgressOperationLabel,
      _ => item.dataType,
    };
    final action = switch (item.action) {
      QueueAction.create => t.actionCreated,
      QueueAction.update => t.actionUpdated,
      QueueAction.delete => t.actionDeleted,
      _ => item.action,
    };
    final suffixe = switch (item.status) {
      QueueStatus.synced => '', // "Rapport journalier créé"
      QueueStatus.syncing => t.statusSendingSuffix,
      QueueStatus.error => t.statusFailedRetrySuffix,
      _ => t.statusOfflineWaitingSuffix,
    };
    return '$quoi $action$suffixe';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.syncScreenTitle),
      body: SafeArea(
        top: false,
        child: ValueListenableBuilder<SyncEtat>(
          valueListenable: SyncService.instance.etat,
          builder: (context, etat, _) {
            final enCours = etat.status == SyncStatus.syncing;
            return FutureBuilder<List<SyncQueueItem>>(
              future: _historique,
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                final chargementHistorique = snapshot.connectionState == ConnectionState.waiting;
                final synced = items.where((i) => i.status == QueueStatus.synced).length;
                final failed = items.where((i) => i.status == QueueStatus.error).length;
                final pending = items.length - synced - failed;

                return RefreshIndicator(
                  onRefresh: () async {
                    await _rafraichirConnectivite();
                    setState(() => _historique = LocalDb.instance.historique());
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(AppRadius.xxxl)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(_connecte ? LucideIcons.wifi : LucideIcons.wifiOff, size: 16, color: Colors.white.withValues(alpha: 0.85)),
                                const SizedBox(width: 8),
                                Text(
                                  (_connecte ? t.connectedLabel : t.offlineLabel).toUpperCase(),
                                  style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.85), letterSpacing: 1.2),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              pending + failed == 0
                                  ? t.allDataUpToDate
                                  : t.itemsToSyncCount(pending + failed),
                              style: AppTheme.display(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, height: 1.2),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              etat.derniereSynchronisation == null
                                  ? '${t.lastSyncLabel} : ${t.neverLabel}'
                                  : '${t.lastSyncLabel} : ${_formaterHeure(t, etat.derniereSynchronisation!)}',
                              style: AppTheme.sans(fontSize: 14, color: Colors.white.withValues(alpha: 0.8)),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: (enCours || !_connecte) ? null : _synchroniser,
                                icon: enCours
                                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Icon(LucideIcons.refreshCw, size: 16, color: Colors.white),
                                label: Text(enCours ? t.syncingInProgress : t.syncNowButton,
                                    style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                                  disabledBackgroundColor: Colors.white.withValues(alpha: 0.12),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(child: _SyncStat(icon: LucideIcons.check, label: t.syncedStatLabel, value: synced, color: AppColors.success)),
                          const SizedBox(width: 12),
                          Expanded(child: _SyncStat(icon: LucideIcons.clock, label: t.pendingDataLabel, value: pending, color: AppColors.warning)),
                          const SizedBox(width: 12),
                          Expanded(child: _SyncStat(icon: LucideIcons.circleAlert, label: t.failedStatLabel, value: failed, color: AppColors.destructive)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(t.historyTitle.toUpperCase(),
                          style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
                      const SizedBox(height: 8),
                      if (chargementHistorique)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      else if (items.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
                          child: Text(t.noLocalOperationYet, style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground)),
                        )
                      else
                        Container(
                          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: List.generate(items.length, (i) {
                              final item = items[i];
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  border: i == items.length - 1 ? null : Border(bottom: BorderSide(color: AppColors.border)),
                                ),
                                child: Row(
                                  children: [
                                    _StateIcon(status: item.status),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(_libelleOperation(t, item),
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w500)),
                                          if (item.status == QueueStatus.error && item.errorMessage != null) ...[
                                            const SizedBox(height: 2),
                                            Text(item.errorMessage!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTheme.sans(fontSize: 11, color: AppColors.destructive)),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Text(_formaterHeure(t, item.updatedAt), style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                  ],
                                ),
                              );
                            }),
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StateIcon extends StatelessWidget {
  final String status;
  const _StateIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final IconData icon;
    switch (status) {
      case QueueStatus.synced:
        bg = AppColors.successMuted;
        fg = AppColors.success;
        icon = LucideIcons.check;
        break;
      case QueueStatus.syncing:
        bg = AppColors.warningMuted;
        fg = AppColors.warning;
        icon = LucideIcons.cloudUpload;
        break;
      case QueueStatus.error:
        bg = AppColors.destructiveMuted;
        fg = AppColors.destructive;
        icon = LucideIcons.circleAlert;
        break;
      default:
        bg = AppColors.muted;
        fg = AppColors.mutedForeground;
        icon = LucideIcons.cloudOff;
    }
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, size: 16, color: fg),
    );
  }
}

class _SyncStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color color;
  const _SyncStat({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
      child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 6),
          Text('$value', style: AppTheme.display(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}
