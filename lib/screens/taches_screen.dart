import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/permissions.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import '../widgets/app_progress_bar.dart';
import 'chantier_detail_screen.dart';
import 'creer_tache_screen.dart';

/// Écran "Tâches". Peut s'utiliser de deux façons :
/// - autonome (permet de filtrer par statut et de repérer d'un coup
///   d'œil les priorités hautes/critiques) ;
/// - intégré comme onglet du détail d'un chantier ([chantierIdFiltre]
///   renseigné, [embedded] à true) : la liste est alors réduite aux
///   tâches de ce seul chantier, sans sélecteur de chantier ni Scaffold
///   propre, sur le même principe que `BudgetScreen`/`GaleriePhotosScreen`.
class TachesScreen extends StatefulWidget {
  /// Restreint la liste aux tâches de ce chantier lorsqu'il est renseigné.
  final String? chantierIdFiltre;

  /// Si vrai, ne construit pas de Scaffold/AppBar propre : à utiliser
  /// lorsque l'écran est affiché comme contenu d'un onglet déjà pourvu
  /// d'un conteneur (ex. l'onglet "Tâches" de ChantierDetailScreen).
  final bool embedded;

  const TachesScreen({super.key, this.chantierIdFiltre, this.embedded = false});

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
      final chantierIdFiltre = widget.chantierIdFiltre;
      List<Chantier> chantiers;
      List<Tache> toutes;
      if (chantierIdFiltre != null) {
        // Onglet intégré à un chantier précis : un seul appel réseau pour
        // ce chantier plutôt que de charger tous les chantiers de
        // l'entreprise puis de filtrer côté client.
        final chantier = await ApiService.fetchChantierById(chantierIdFiltre);
        chantiers = [chantier];
        toutes = await ApiService.fetchTachesDuChantier(chantierIdFiltre);
      } else {
        chantiers = await ApiService.fetchChantiers();
        final tachesParChantier = await Future.wait(
            chantiers.map((c) => ApiService.fetchTachesDuChantier(c.id)));
        toutes = tachesParChantier.expand((t) => t).toList();
      }
      final utilisateurs = await ApiService.fetchEquipe();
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
            e is ApiException ? e.message : AppLocalizations.of(context).loadTasksError;
        _chargement = false;
      });
    }
  }

  Color _prioriteColor(TachePriorite p) {
    switch (p) {
      case TachePriorite.basse:
        return AppColors.mutedForeground;
      case TachePriorite.normale:
        return AppColors.brand;
      case TachePriorite.haute:
        return AppColors.warning;
      case TachePriorite.critique:
        return AppColors.destructive;
    }
  }

  Color _statutColor(TacheStatut s) {
    switch (s) {
      case TacheStatut.aFaire:
        return AppColors.mutedForeground;
      case TacheStatut.enCours:
        return AppColors.warning;
      case TacheStatut.terminee:
        return AppColors.success;
    }
  }

  Future<void> _ouvrirCreationTache() async {
    if (_chantiersParId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).noSiteForTaskCreation),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }
    final cree = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreerTacheScreen(
          chantiers: _chantiersParId.values.toList(),
          utilisateurs: _utilisateursParId.values.toList(),
          chantierIdInitial: widget.chantierIdFiltre,
        ),
      ),
    );
    if (cree == true) {
      _charger();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final toutes = _toutes;
    final taches = _filtre == null
        ? toutes
        : toutes.where((t) => t.statut == _filtre).toList();
    final ouvertes = toutes.where((t) => t.statut != TacheStatut.terminee).length;
    final langCode = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat(
        'd MMM', langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR'));
    final embedded = widget.embedded;

    // Le backend (TacheController#creer) exige TACHES_GERER : ce bouton
    // ne doit donc apparaître que pour les rôles qui l'ont (Admin
    // Entreprise, Conducteur, Ingénieur), sous peine d'un 403 après coup
    // pour Chef de chantier / Client, qui n'ont que TACHES_CONSULTER.
    final content = Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(embedded ? 0 : 20, embedded ? 0 : 16, embedded ? 0 : 20, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // En intégration dans le détail d'un chantier, l'onglet
              // porte déjà le libellé "Tâches" : on n'y répète pas le
              // grand titre, seulement le compteur, filtré sur ce
              // chantier plutôt que "tous les chantiers".
              embedded
                  ? Text(loc.openTasksCountForSite(ouvertes),
                      style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(loc.tasksTitle, style: AppTheme.display(fontSize: 24, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(loc.openTasksCount(ouvertes),
                            style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground)),
                      ],
                    ),
              if (ApiService.utilisateurCourant.can(Permission.tachesGerer))
                GestureDetector(
                  onTap: _chargement ? null : _ouvrirCreationTache,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Icon(LucideIcons.plus, size: 20, color: AppColors.primaryForeground),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: embedded ? 0 : 20),
            child: Row(
              children: [
                _filterChip(loc.filterAll, null),
                const SizedBox(width: 8),
                _filterChip(loc.filterTodo, TacheStatut.aFaire),
                const SizedBox(width: 8),
                _filterChip(loc.filterInProgress, TacheStatut.enCours),
                const SizedBox(width: 8),
                _filterChip(loc.filterDone, TacheStatut.terminee),
              ],
            ),
          ),
        ),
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
                                style: AppTheme.sans(color: AppColors.mutedForeground)),
                            const SizedBox(height: 16),
                            ElevatedButton(onPressed: _charger, child: Text(loc.retry)),
                          ],
                        ),
                      ),
                    )
                  : taches.isEmpty
                      ? Center(
                          child: Text(loc.noTaskForFilter,
                              style: AppTheme.sans(color: AppColors.mutedForeground)))
                      : RefreshIndicator(
                          onRefresh: _charger,
                          child: ListView.separated(
                            padding: EdgeInsets.fromLTRB(embedded ? 0 : 20, 4, embedded ? 0 : 20, 24),
                            itemCount: taches.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, i) {
                              final t = taches[i];
                              final chantier = _chantiersParId[t.chantierId];
                              final responsable = _utilisateursParId[t.responsableId];

                              return Container(
                                decoration: BoxDecoration(
                                  color: AppColors.card,
                                  borderRadius: BorderRadius.circular(AppRadius.xl),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(AppRadius.xl),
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
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(t.titre,
                                                      style: AppTheme.sans(fontWeight: FontWeight.w600, fontSize: 14)),
                                                  // Le lien vers le chantier n'a de sens que dans la
                                                  // vue transversale : dans l'onglet intégré au
                                                  // détail d'un chantier, on s'y trouve déjà.
                                                  if (!embedded) ...[
                                                    const SizedBox(height: 4),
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
                                                            style: AppTheme.sans(
                                                                fontSize: 12,
                                                                color: AppColors.mutedForeground,
                                                                decoration: TextDecoration.underline),
                                                          ),
                                                          const SizedBox(width: 2),
                                                          Icon(LucideIcons.externalLink,
                                                              size: 11, color: AppColors.mutedForeground),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: _prioriteColor(t.priorite).withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                t.priorite.label.toUpperCase(),
                                                style: AppTheme.sans(
                                                    fontSize: 10, fontWeight: FontWeight.w700, color: _prioriteColor(t.priorite)),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        AppProgressBar(value: t.avancement.round(), barColor: _statutColor(t.statut)),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(LucideIcons.calendarDays,
                                                    size: 13, color: AppColors.mutedForeground),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${fmt.format(t.dateDebut)} → ${fmt.format(t.dateFin)}',
                                                  style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground),
                                                ),
                                              ],
                                            ),
                                            if (responsable != null)
                                              Row(
                                                children: [
                                                  CircleAvatar(
                                                    radius: 9,
                                                    backgroundColor: AppColors.brand,
                                                    child: Text(
                                                      responsable.initiales,
                                                      style: const TextStyle(
                                                          color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                    decoration: BoxDecoration(
                                                      color: _statutColor(t.statut).withValues(alpha: 0.12),
                                                      borderRadius: BorderRadius.circular(999),
                                                    ),
                                                    child: Text(
                                                      t.statut.label,
                                                      style: TextStyle(
                                                        color: _statutColor(t.statut),
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w700,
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
    );

    if (embedded) return content;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(child: content),
    );
  }

  Widget _filterChip(String label, TacheStatut? statut) {
    final selected = _filtre == statut;
    return GestureDetector(
      onTap: () => setState(() => _filtre = statut),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandMuted : AppColors.secondary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.brand : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTheme.sans(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.brand : AppColors.foreground,
          ),
        ),
      ),
    );
  }
}
