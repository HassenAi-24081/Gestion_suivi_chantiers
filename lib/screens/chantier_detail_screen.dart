import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:suivi_chantiers/models/rapport_journalier.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import 'package:suivi_chantiers/models/permissions.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/tache.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/gantt_chart.dart';
import 'rapport_journalier_screen.dart';
import 'rapport_detail_screen.dart';
import 'galerie_photos_screen.dart';
import 'budget_screen.dart';

class ChantierDetailScreen extends StatefulWidget {
  final String chantierId;

  const ChantierDetailScreen({super.key, required this.chantierId});

  @override
  State<ChantierDetailScreen> createState() => _ChantierDetailScreenState();
}

class _ChantierDetailScreenState extends State<ChantierDetailScreen> {
  bool _chargement = true;
  String? _erreur;
  Chantier? _chantier;
  ChantierIndicateurs? _indicateurs;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final chantier = await ApiService.fetchChantierById(widget.chantierId);
      final indicateurs = await ApiService.fetchIndicateurs(widget.chantierId);
      if (!mounted) return;
      setState(() {
        _chantier = chantier;
        _indicateurs = indicateurs;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger ce chantier.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_erreur != null || _chantier == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chantier')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_erreur ?? 'Chantier introuvable.',
                    textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
              ],
            ),
          ),
        ),
      );
    }

    final chantier = _chantier!;
    final indicateur = _indicateurs?.indicateurSante ?? Indicateur.ok;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(chantier.nom, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: AppColors.orange,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Planning'),
              Tab(text: 'Rapports'),
              Tab(text: 'Budget'),
              Tab(text: 'Photos'),
              Tab(text: 'Équipe'),
            ],
          ),
        ),
        floatingActionButton: ApiService.utilisateurCourant.can(Permission.rapportsCreer)
            ? FloatingActionButton.extended(
                backgroundColor: AppColors.orange,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Rapport du jour'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) =>
                          RapportJournalierScreen(chantierId: widget.chantierId)),
                ),
              )
            : null,
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.surface,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chantier.adresse,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormat('d MMM yyyy', 'fr_FR').format(chantier.dateDebut)} → ${DateFormat('d MMM yyyy', 'fr_FR').format(chantier.dateFin)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          chantier.statut.label,
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(indicateur: indicateur),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: _PlanningTab(chantierId: widget.chantierId),
                  ),
                  _RapportsTab(chantierId: widget.chantierId),
                  BudgetScreen(chantierId: widget.chantierId, embedded: true),
                  GaleriePhotosScreen(chantierId: widget.chantierId, embedded: true),
                  _EquipeTab(chantierId: widget.chantierId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanningTab extends StatefulWidget {
  final String chantierId;
  const _PlanningTab({required this.chantierId});

  @override
  State<_PlanningTab> createState() => _PlanningTabState();
}

class _PlanningTabState extends State<_PlanningTab> {
  bool _chargement = true;
  String? _erreur;
  List<Tache> _taches = [];
  Map<String, Utilisateur> _utilisateursParId = {};

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final taches = await ApiService.fetchTachesDuChantier(widget.chantierId);
      final utilisateurs = await ApiService.fetchUtilisateurs();
      if (!mounted) return;
      setState(() {
        _taches = taches;
        _utilisateursParId = {for (final u in utilisateurs) u.id: u};
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger le planning.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    return GanttChart(taches: _taches, utilisateursParId: _utilisateursParId);
  }
}

class _RapportsTab extends StatefulWidget {
  final String chantierId;
  const _RapportsTab({required this.chantierId});

  @override
  State<_RapportsTab> createState() => _RapportsTabState();
}

class _RapportsTabState extends State<_RapportsTab> {
  bool _chargement = true;
  String? _erreur;
  List<RapportJournalier> _rapports = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final rapports = await ApiService.fetchRapportsDuChantier(widget.chantierId);
      if (!mounted) return;
      setState(() {
        _rapports = rapports;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger les rapports.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    final rapports = _rapports;
    if (rapports.isEmpty) {
      return const Center(child: Text('Aucun rapport pour le moment.'));
    }
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: rapports.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final r = rapports[i];
          final syncColor = switch (r.statutSync) {
            SyncStatus.offline => AppColors.offline,
            SyncStatus.syncing => AppColors.syncing,
            SyncStatus.synced => AppColors.synced,
          };
          return Card(
            child: ListTile(
              onTap: () async {
                final modifie = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => RapportDetailScreen(rapport: r)),
                );
                if (modifie == true) _charger();
              },
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                backgroundColor: syncColor.withValues(alpha: 0.15),
                child: Icon(
                  r.signe ? Icons.verified_outlined : Icons.edit_note_outlined,
                  color: syncColor,
                  size: 20,
                ),
              ),
              title: Text(DateFormat('EEEE d MMMM', 'fr_FR').format(r.date)),
              subtitle: Text(
                '${r.meteo} · Effectif : ${r.effectif} · ${r.statutValidation.label}${r.incidents.isNotEmpty ? '\n${r.incidents}' : ''}',
              ),
              isThreeLine: r.incidents.isNotEmpty,
              trailing: Icon(
                switch (r.statutSync) {
                  SyncStatus.offline => Icons.cloud_off_rounded,
                  SyncStatus.syncing => Icons.sync_rounded,
                  SyncStatus.synced => Icons.cloud_done_rounded,
                },
                color: syncColor,
                size: 18,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EquipeTab extends StatefulWidget {
  final String chantierId;
  const _EquipeTab({required this.chantierId});

  @override
  State<_EquipeTab> createState() => _EquipeTabState();
}

class _EquipeTabState extends State<_EquipeTab> {
  bool _chargement = true;
  String? _erreur;
  List<Utilisateur> _equipe = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final tous = await ApiService.fetchUtilisateurs();
      final equipe = tous.where((u) => u.chantiersAssignes.contains(widget.chantierId)).toList();
      if (!mounted) return;
      setState(() {
        _equipe = equipe;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : "Impossible de charger l'équipe.";
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    final equipe = _equipe;
    if (equipe.isEmpty) {
      return const Center(child: Text('Aucun intervenant assigné.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: equipe.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final u = equipe[i];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.navy,
              child: Text(u.initiales,
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
            ),
            title: Text(u.nomComplet,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(u.role.label),
            trailing: Text(u.telephone,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ),
        );
      },
    );
  }
}
