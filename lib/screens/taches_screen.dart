import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
import '../models/permissions.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import 'chantier_detail_screen.dart';
import 'creer_tache_screen.dart';

/// Écran "Tâches" — vue transversale de toutes les tâches, tous chantiers
/// confondus. N'existait pas encore : les tâches n'étaient visibles que
/// noyées dans le Gantt de chaque chantier. Ici on peut filtrer par statut
/// et repérer d'un coup d'œil les priorités hautes/critiques.
class TachesScreen extends StatefulWidget {
  const TachesScreen({super.key});

  @override
  State<TachesScreen> createState() => _TachesScreenState();
}

class _TachesScreenState extends State<TachesScreen> {
  TacheStatut? _filtre;

  bool _chargement = true;
  String? _erreur;
  List<Tache> _toutes = [];
  Map<String, Chantier> _chantiersParId = {};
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
      final chantiers = await ApiService.fetchChantiers();
      final utilisateurs = await ApiService.fetchEquipe();
      final tachesParChantier = await Future.wait(
          chantiers.map((c) => ApiService.fetchTachesDuChantier(c.id)));
      final toutes = tachesParChantier.expand((t) => t).toList();
      if (!mounted) return;
      setState(() {
        _toutes = toutes;
        _chantiersParId = {for (final c in chantiers) c.id: c};
        _utilisateursParId = {for (final u in utilisateurs) u.id: u};
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur =
            e is ApiException ? e.message : 'Impossible de charger les tâches.';
        _chargement = false;
      });
    }
  }

  Color _prioriteColor(TachePriorite p) {
    switch (p) {
      case TachePriorite.basse:
        return AppColors.textSecondary;
      case TachePriorite.normale:
        return AppColors.navy;
      case TachePriorite.haute:
        return AppColors.statusWarning;
      case TachePriorite.critique:
        return AppColors.statusDanger;
    }
  }

  Future<void> _ouvrirCreationTache() async {
    if (_chantiersParId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun chantier disponible pour créer une tâche.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }
    final cree = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreerTacheScreen(
          chantiers: _chantiersParId.values.toList(),
          utilisateurs: _utilisateursParId.values.toList(),
        ),
      ),
    );
    if (cree == true) {
      _charger();
    }
  }

  Color _statutColor(TacheStatut s) {
    switch (s) {
      case TacheStatut.aFaire:
        return AppColors.textSecondary;
      case TacheStatut.enCours:
        return AppColors.statusWarning;
      case TacheStatut.terminee:
        return AppColors.statusOk;
    }
  }

  @override
  Widget build(BuildContext context) {
    final toutes = _toutes;
    final taches = _filtre == null
        ? toutes
        : toutes.where((t) => t.statut == _filtre).toList();
    final fmt = DateFormat('d MMM', 'fr_FR');

    return Scaffold(
      appBar: AppBar(title: const Text('Tâches')),
      // Le backend (TacheController#creer) exige TACHES_GERER : ce bouton
      // ne doit donc apparaître que pour les rôles qui l'ont (Admin
      // Entreprise, Conducteur, Ingénieur), sous peine d'un 403 après coup
      // pour Chef de chantier / Client, qui n'ont que TACHES_CONSULTER.
      floatingActionButton: ApiService.utilisateurCourant.can(Permission.tachesGerer)
          ? FloatingActionButton.extended(
              onPressed: _chargement ? null : _ouvrirCreationTache,
              icon: const Icon(Icons.add),
              label: const Text('Créer une tâche'),
              backgroundColor: AppColors.orange,
            )
          : null,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('Toutes', null),
                  const SizedBox(width: 8),
                  _filterChip('À faire', TacheStatut.aFaire),
                  const SizedBox(width: 8),
                  _filterChip('En cours', TacheStatut.enCours),
                  const SizedBox(width: 8),
                  _filterChip('Terminées', TacheStatut.terminee),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _chargement
                ? const Center(child: CircularProgressIndicator())
                : _erreur != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_erreur!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: AppColors.textSecondary)),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                  onPressed: _charger,
                                  child: const Text('Réessayer')),
                            ],
                          ),
                        ),
                      )
                    : taches.isEmpty
                        ? const Center(
                            child: Text('Aucune tâche pour ce filtre.'))
                        : RefreshIndicator(
                            onRefresh: _charger,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: taches.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final t = taches[i];
                                final chantier = _chantiersParId[t.chantierId];
                                final responsable =
                                    _utilisateursParId[t.responsableId];

                                return Card(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () async {
                                      final modifie = await Navigator.of(context).push<bool>(
                                        MaterialPageRoute(
                                          builder: (_) => CreerTacheScreen(
                                            chantiers: _chantiersParId.values.toList(),
                                            utilisateurs: _utilisateursParId.values.toList(),
                                            tacheExistante: t,
                                          ),
                                        ),
                                      );
                                      if (modifie == true) _charger();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 4,
                                                height: 34,
                                                decoration: BoxDecoration(
                                                  color: _prioriteColor(
                                                      t.priorite),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(t.titre,
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            fontSize: 14)),
                                                    const SizedBox(height: 2),
                                                    InkWell(
                                                      onTap: () => Navigator.of(context).push(
                                                        MaterialPageRoute(
                                                          builder: (_) => ChantierDetailScreen(
                                                              chantierId: t.chantierId),
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            chantier?.nom ?? '—',
                                                            style: const TextStyle(
                                                                fontSize: 12,
                                                                decoration: TextDecoration.underline,
                                                                color: AppColors
                                                                    .textSecondary),
                                                          ),
                                                          const SizedBox(width: 2),
                                                          const Icon(Icons.open_in_new_rounded,
                                                              size: 11, color: AppColors.textSecondary),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color:
                                                      _prioriteColor(t.priorite)
                                                          .withValues(
                                                              alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  t.priorite.label,
                                                  style: TextStyle(
                                                    color: _prioriteColor(
                                                        t.priorite),
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            child: LinearProgressIndicator(
                                              value: t.avancement / 100,
                                              minHeight: 7,
                                              backgroundColor:
                                                  AppColors.divider,
                                              valueColor:
                                                  AlwaysStoppedAnimation(
                                                      _statutColor(t.statut)),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(
                                                      Icons.event_outlined,
                                                      size: 13,
                                                      color: AppColors
                                                          .textSecondary),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    '${fmt.format(t.dateDebut)} → ${fmt.format(t.dateFin)}',
                                                    style: const TextStyle(
                                                        fontSize: 11,
                                                        color: AppColors
                                                            .textSecondary),
                                                  ),
                                                ],
                                              ),
                                              if (responsable != null)
                                                Row(
                                                  children: [
                                                    CircleAvatar(
                                                      radius: 9,
                                                      backgroundColor:
                                                          AppColors.navy,
                                                      child: Text(
                                                        responsable.initiales,
                                                        style: const TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 9,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 8,
                                                          vertical: 3),
                                                      decoration: BoxDecoration(
                                                        color: _statutColor(
                                                                t.statut)
                                                            .withValues(
                                                                alpha: 0.12),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20),
                                                      ),
                                                      child: Text(
                                                        t.statut.label,
                                                        style: TextStyle(
                                                          color: _statutColor(
                                                              t.statut),
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, TacheStatut? statut) {
    final selected = _filtre == statut;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filtre = statut),
      selectedColor: AppColors.orangeLight,
      labelStyle: TextStyle(
        color: selected ? AppColors.orange : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected ? AppColors.orange : AppColors.divider,
        ),
      ),
      backgroundColor: AppColors.background,
    );
  }
}
