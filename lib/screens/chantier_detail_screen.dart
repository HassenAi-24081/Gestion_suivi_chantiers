import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:suivi_chantiers/models/rapport_journalier.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../logic/regles_metier.dart';
import '../theme/app_theme.dart';
import '../widgets/status_badge.dart';
import '../widgets/gantt_chart.dart';
import 'rapport_journalier_screen.dart';
import 'galerie_photos_screen.dart';
import 'budget_screen.dart';

class ChantierDetailScreen extends StatelessWidget {
  final String chantierId;

  const ChantierDetailScreen({super.key, required this.chantierId});

  @override
  Widget build(BuildContext context) {
    final chantier = MockData.chantierById(chantierId);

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
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.orange,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: const Text('Rapport du jour'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) =>
                    RapportJournalierScreen(chantierId: chantierId)),
          ),
        ),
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
                  StatusBadge(
                      indicateur: ReglesMetier.indicateurSante(chantier)),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: GanttChart(
                        taches: MockData.tachesDuChantier(chantierId)),
                  ),
                  _RapportsTab(chantierId: chantierId),
                  BudgetScreen(chantierId: chantierId, embedded: true),
                  GaleriePhotosScreen(chantierId: chantierId, embedded: true),
                  _EquipeTab(chantierId: chantierId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RapportsTab extends StatelessWidget {
  final String chantierId;
  const _RapportsTab({required this.chantierId});

  @override
  Widget build(BuildContext context) {
    final rapports = MockData.rapportsDuChantier(chantierId);
    if (rapports.isEmpty) {
      return const Center(child: Text('Aucun rapport pour le moment.'));
    }
    return ListView.separated(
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
    );
  }
}

class _EquipeTab extends StatelessWidget {
  final String chantierId;
  const _EquipeTab({required this.chantierId});

  @override
  Widget build(BuildContext context) {
    final equipe = MockData.utilisateurs
        .where((u) => u.chantiersAssignes.contains(chantierId))
        .toList();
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
