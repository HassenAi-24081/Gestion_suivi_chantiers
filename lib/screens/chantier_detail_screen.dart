import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:suivi_chantiers/models/rapport_journalier.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import 'package:suivi_chantiers/models/permissions.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/chantier_indicateurs.dart';
import '../models/tache.dart';
import '../theme/app_theme.dart';
import '../widgets/app_progress_bar.dart';
import '../widgets/screen_header.dart';
import '../widgets/status_badge.dart';
import 'rapport_journalier_screen.dart';
import 'rapport_detail_screen.dart';
import 'galerie_photos_screen.dart';
import 'budget_screen.dart';
import 'taches_screen.dart';

class ChantierDetailScreen extends StatefulWidget {
  final String chantierId;

  const ChantierDetailScreen({super.key, required this.chantierId});

  @override
  State<ChantierDetailScreen> createState() => _ChantierDetailScreenState();
}

class _ChantierDetailScreenState extends State<ChantierDetailScreen>
    with SingleTickerProviderStateMixin {
  bool _chargement = true;
  String? _erreur;
  Chantier? _chantier;
  ChantierIndicateurs? _indicateurs;
  int _ongletActif = 0;

  /// Pilote le repli/dépli du bandeau au-dessus des onglets (0 = déplié,
  /// position normale ; 1 = replié, onglets remontés vers le haut). Piloté
  /// en direct pendant le glissement (voir [_onOngletsDragUpdate]) puis
  /// animé jusqu'à la position la plus proche au relâchement (voir
  /// [_onOngletsDragEnd]), pour un mouvement fluide dans les deux sens.
  late final AnimationController _repliBandeau = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 0,
  );

  /// Hauteur approximative du bandeau (carte d'avancement + tuiles de
  /// stats + espacement) utilisée pour convertir un déplacement de doigt
  /// en variation de [_repliBandeau] — n'a pas besoin d'être exacte,
  /// seulement cohérente avec la vitesse ressentie du geste.
  static const double _hauteurBandeau = 230;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _repliBandeau.dispose();
    super.dispose();
  }

  void _onOngletsDragUpdate(DragUpdateDetails details) {
    // Glisser vers le haut (delta.dy négatif) doit rapprocher le bandeau
    // de son état replié (valeur croissante vers 1) ; glisser vers le bas
    // fait l'inverse. Pas d'animation ici : la valeur suit le doigt 1:1
    // pour rester réactive pendant le geste, seul le relâchement anime.
    final delta = -details.delta.dy / _hauteurBandeau;
    _repliBandeau.value = (_repliBandeau.value + delta).clamp(0.0, 1.0);
  }

  void _onOngletsDragEnd(DragEndDetails details) {
    final vitesse = details.primaryVelocity ?? 0;
    // Un mouvement franc (vitesse au-delà du seuil) tranche dans son sens
    // même si on n'a pas dépassé la moitié du parcours ; sinon on retombe
    // sur la position la plus proche, comme un tiroir à mi-course.
    final bool repli = vitesse.abs() > 250 ? vitesse < 0 : _repliBandeau.value > 0.5;
    _repliBandeau.animateTo(repli ? 1.0 : 0.0, curve: Curves.easeOutCubic);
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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadSiteError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_chargement) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_erreur != null || _chantier == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: ScreenHeader(title: t.siteFieldLabel),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_erreur ?? t.siteNotFound,
                    textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
                const SizedBox(height: 16),
                ElevatedButton(onPressed: _charger, child: Text(t.retry)),
              ],
            ),
          ),
        ),
      );
    }

    final chantier = _chantier!;
    final indicateur = _indicateurs?.indicateurSante ?? Indicateur.ok;
    final avancement = (_indicateurs?.avancementReel ?? 0).round();
    final user = ApiService.utilisateurCourant;
    final langCode = Localizations.localeOf(context).languageCode;
    final dateLocale = langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR');
    final budgetConsomme = chantier.budget == 0
        ? 0
        : (((_indicateurs?.budgetRealise ?? 0) / chantier.budget) * 100).round();

    // Onglets filtrés selon les permissions du rôle connecté : chacun
    // reflète exactement la permission exigée par le contrôleur backend
    // correspondant (TacheController/RapportJournalierController pour
    // Planning/Rapports, UtilisateurController#listerEquipe pour Équipe),
    // afin qu'un rôle qui n'a pas le droit de consulter ces données (ex.
    // Client) ne voie même pas l'onglet plutôt que d'atterrir sur un 403.
    // Budget est réservé à Admin Entreprise / Conducteur
    // (Permission.budgetConsulter) ; Photos ne dépend que de
    // Permission.chantiersConsulter, commune à tous les rôles, donc
    // toujours affiché.
    final onglets = <(String, WidgetBuilder)>[
      if (user.can(Permission.tachesConsulter))
        (
          t.planningTabLabel,
          (_) => _PlanningTab(chantierId: widget.chantierId, chantier: chantier, indicateurs: _indicateurs)
        ),
      // Onglet "Tâches" — anciennement une page transversale accessible
      // depuis la navigation basse (voir AccueilScreen), désormais
      // rattachée au chantier dont elle affiche exclusivement les
      // tâches (création/édition incluses, filtrées sur ce chantier).
      if (user.can(Permission.tachesConsulter))
        (
          t.tasksTabTitle,
          (_) => TachesScreen(chantierIdFiltre: widget.chantierId, embedded: true)
        ),
      if (user.can(Permission.rapportsConsulter))
        (t.reportsTabLabel, (_) => _RapportsTab(chantierId: widget.chantierId)),
      if (user.can(Permission.budgetConsulter))
        (t.budgetTabLabel, (_) => BudgetScreen(chantierId: widget.chantierId, embedded: true)),
      (t.photosTabLabel, (_) => GaleriePhotosScreen(chantierId: widget.chantierId, embedded: true)),
      if (user.can(Permission.equipeConsulter))
        (t.teamTabLabel, (_) => _EquipeTab(chantierId: widget.chantierId, chantier: chantier)),
    ];
    final ongletActif = _ongletActif.clamp(0, onglets.length - 1);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(
        title: chantier.nom,
        subtitle: '${chantier.adresse} · ${chantier.statut.label}',
      ),
      floatingActionButton: ApiService.utilisateurCourant.can(Permission.rapportsCreer)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.brand,
              icon: const Icon(Icons.add_a_photo_outlined, color: Colors.white),
              label: Text(t.dailyReportButton, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) =>
                        RapportJournalierScreen(chantierId: widget.chantierId)),
              ),
            )
          : null,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Bandeau d'avancement + stats : sa hauteur se réduit à zéro
            // (via heightFactor) au fil de _repliBandeau, ce qui remonte
            // visuellement la barre d'onglets juste en dessous et rend
            // l'espace à son contenu — voir _onOngletsDragUpdate/End,
            // déclenchés depuis le geste vertical sur la barre d'onglets.
            AnimatedBuilder(
              animation: _repliBandeau,
              builder: (context, child) {
                return ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1 - _repliBandeau.value,
                    child: Opacity(
                      opacity: (1 - _repliBandeau.value * 1.6).clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(gradient: AppColors.brandGradient, borderRadius: BorderRadius.circular(AppRadius.xxxl)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StatusBadge(
                                indicateur: indicateur,
                                backgroundOverride: Colors.white.withValues(alpha: 0.2),
                                foregroundOverride: Colors.white,
                              ),
                              const SizedBox(height: 12),
                              Text('$avancement%',
                                  style: AppTheme.display(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white, height: 1.0)),
                              const SizedBox(height: 4),
                              Text(t.planningProgressLabel,
                                  style: AppTheme.sans(fontSize: 14, color: Colors.white.withValues(alpha: 0.75))),
                            ],
                          ),
                          ProgressRing(
                            value: avancement,
                            size: 92,
                            stroke: 8,
                            child: Text('$avancement%', style: AppTheme.display(fontSize: 16, color: Colors.white)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StatTile(
                            icon: LucideIcons.calendarDays,
                            label: t.siteFieldLabel,
                            value: DateFormat('d MMM', dateLocale).format(chantier.dateFin),
                          ),
                        ),
                        if (user.can(Permission.budgetConsulter)) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              icon: LucideIcons.wallet,
                              label: t.budgetTabLabel,
                              value: '$budgetConsomme%',
                            ),
                          ),
                        ],
                        if (chantier.conducteurNom != null && chantier.conducteurNom!.isNotEmpty) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatTile(
                              icon: LucideIcons.hardHat,
                              label: t.conducteurLabel,
                              value: chantier.conducteurNom!,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _repliBandeau,
              builder: (context, child) => SizedBox(height: 20 * (1 - _repliBandeau.value)),
            ),
            // Barre d'onglets — le glissement vertical dessus pilote le
            // repli du bandeau au-dessus (voir _repliBandeau) ; le tap
            // continue de changer d'onglet normalement, les deux gestes
            // ne se chevauchant pas (axes différents).
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragUpdate: _onOngletsDragUpdate,
              onVerticalDragEnd: _onOngletsDragEnd,
              child: Container(
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Petite poignée pour signaler que la barre se glisse
                    // verticalement — sans elle, rien n'indique que ce
                    // geste existe.
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 32,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 44,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: List.generate(onglets.length, (i) {
                          final active = i == ongletActif;
                          return Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: GestureDetector(
                              onTap: () => setState(() => _ongletActif = i),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  border: Border(bottom: BorderSide(color: active ? AppColors.brand : Colors.transparent, width: 2)),
                                ),
                                child: Text(
                                  onglets[i].$1,
                                  style: AppTheme.sans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: active ? AppColors.foreground : AppColors.mutedForeground,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Builder(builder: onglets[ongletActif].$2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _StatTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.mutedForeground),
          const SizedBox(height: 8),
          Text(value, overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700, height: 1.0)),
          const SizedBox(height: 4),
          Text(label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}

class _PlanningTab extends StatefulWidget {
  final String chantierId;
  final Chantier chantier;
  final ChantierIndicateurs? indicateurs;
  const _PlanningTab({
    required this.chantierId,
    required this.chantier,
    required this.indicateurs,
  });

  @override
  State<_PlanningTab> createState() => _PlanningTabState();
}

class _PlanningTabState extends State<_PlanningTab> {
  bool _chargement = true;
  String? _erreur;
  List<Tache> _taches = [];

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
      if (!mounted) return;
      setState(() {
        _taches = taches;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadPlanningError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: Text(t.retry)),
          ],
        ),
      );
    }

    // Avancement : priorité au calcul serveur (règle §12.1, cohérent avec
    // le badge de santé affiché en en-tête), repli sur une simple moyenne
    // locale des tâches si les indicateurs n'ont pas pu être chargés.
    final avancement = widget.indicateurs?.avancementReel ??
        (_taches.isEmpty
            ? 0.0
            : _taches.map((t) => t.avancement).reduce((a, b) => a + b) / _taches.length);

    final joursRestants = widget.chantier.dateFin
        .difference(DateTime.now())
        .inDays;
    final enRetard = joursRestants < 0;
    // Durée jugée "longue" à partir de 2 mois restants : au-delà, le
    // décompte en jours seul devient peu lisible, on affiche donc aussi
    // une estimation en mois.
    final dureeLongue = joursRestants.abs() > 60;
    final moisRestants = (joursRestants.abs() / 30).floor();

    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Row(
            children: [
              Expanded(
                child: _PlanningStatCard(
                  icon: LucideIcons.chartPie,
                  label: t.planningProgressLabel,
                  value: '${avancement.toStringAsFixed(0)}%',
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PlanningStatCard(
                  icon: enRetard ? LucideIcons.triangleAlert : LucideIcons.calendarClock,
                  label: enRetard ? t.planningOverdueLabel : t.planningDaysRemainingLabel,
                  value: enRetard ? '${-joursRestants}' : '$joursRestants',
                  color: enRetard ? AppColors.destructive : AppColors.warning,
                ),
              ),
            ],
          ),
          if (dureeLongue) ...[
            const SizedBox(height: 12),
            _PlanningStatCard(
              icon: LucideIcons.calendarRange,
              label: t.planningMonthsRemainingLabel,
              value: '$moisRestants',
              color: AppColors.mutedForeground,
              fullWidth: true,
            ),
          ],
          const SizedBox(height: 20),
          Text(t.planningTasksListLabel, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_taches.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(t.planningNoTasks, style: AppTheme.sans(color: AppColors.mutedForeground)),
              ),
            )
          else
            for (final tache in _taches) _PlanningTaskTile(tache: tache),
        ],
      ),
    );
  }
}

class _PlanningStatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool fullWidth;

  const _PlanningStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value, style: AppTheme.display(fontSize: 19, fontWeight: FontWeight.w800, color: color)),
                Text(label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanningTaskTile extends StatelessWidget {
  final Tache tache;
  const _PlanningTaskTile({required this.tache});

  Color get _statusColor {
    switch (tache.statut) {
      case TacheStatut.terminee:
        return AppColors.success;
      case TacheStatut.enCours:
        return AppColors.warning;
      case TacheStatut.aFaire:
        return AppColors.mutedForeground;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(tache.titre, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  tache.statut.label,
                  style: AppTheme.sans(fontSize: 10, fontWeight: FontWeight.w700, color: _statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppProgressBar(value: tache.avancement.round(), barColor: _statusColor),
          const SizedBox(height: 6),
          Text('${tache.avancement.toStringAsFixed(0)}%', style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadReportsError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: Text(t.retry)),
          ],
        ),
      );
    }
    final rapports = _rapports;
    if (rapports.isEmpty) {
      return Center(child: Text(t.noReportYet, style: AppTheme.sans(color: AppColors.mutedForeground)));
    }
    final langCode = Localizations.localeOf(context).languageCode;
    final dateLocale = langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR');
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: rapports.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final r = rapports[i];
          final syncColor = r.statutSync.color;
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
                  MaterialPageRoute(builder: (_) => RapportDetailScreen(rapport: r)),
                );
                if (modifie == true) _charger();
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: syncColor.withValues(alpha: 0.12), shape: BoxShape.circle),
                      child: Icon(
                        r.signe ? Icons.verified_outlined : Icons.edit_note_outlined,
                        color: syncColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(DateFormat('EEEE d MMMM', dateLocale).format(r.date),
                              style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(
                            t.weatherWorkforceStatus(r.meteo, '${r.effectif}', r.statutValidation.label),
                            style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground),
                          ),
                          if (r.incidents.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(r.incidents, style: AppTheme.sans(fontSize: 12, color: AppColors.destructive)),
                          ],
                        ],
                      ),
                    ),
                    Icon(r.statutSync.icon, color: syncColor, size: 18),
                  ],
                ),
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
  final Chantier chantier;
  const _EquipeTab({required this.chantierId, required this.chantier});

  @override
  State<_EquipeTab> createState() => _EquipeTabState();
}

class _EquipeTabState extends State<_EquipeTab> {
  bool _chargement = true;
  String? _erreur;
  List<Utilisateur> _equipe = [];

  /// Id du conducteur pour cette liste (utilisé pour lui accoler un badge
  /// distinct — voir itemBuilder). Le conducteur est un champ à part du
  /// chantier (Chantier#conducteurId), distinct de l'équipe
  /// (chantiersAssignes) : voir _charger, qui l'ajoute explicitement.
  String get _conducteurId => widget.chantier.conducteurId;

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
      final tous = await ApiService.fetchEquipe();
      final equipe = tous.where((u) => u.chantiersAssignes.contains(widget.chantierId)).toList();
      // Le conducteur de travaux n'apparaît pas forcément dans
      // chantiersAssignes (voir Chantier#conducteur côté backend, distinct
      // de Chantier#equipe) : on l'ajoute explicitement en tête de liste
      // s'il n'y figure pas déjà, pour qu'il reste visible dans cet onglet
      // même s'il n'a par ailleurs aucune tâche qui l'y aurait rattaché.
      if (_conducteurId.isNotEmpty && !equipe.any((u) => u.id == _conducteurId)) {
        Utilisateur? conducteur;
        for (final u in tous) {
          if (u.id == _conducteurId) {
            conducteur = u;
            break;
          }
        }
        if (conducteur != null) equipe.insert(0, conducteur);
      }
      if (!mounted) return;
      setState(() {
        _equipe = equipe;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadTeamError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_chargement) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _charger, child: Text(t.retry)),
          ],
        ),
      );
    }
    final equipe = _equipe;
    if (equipe.isEmpty) {
      return Center(child: Text(t.noTeamMemberAssigned, style: AppTheme.sans(color: AppColors.mutedForeground)));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: equipe.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final u = equipe[i];
        final estConducteur = u.id == _conducteurId;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: estConducteur ? AppColors.brand : AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.brandMuted, shape: BoxShape.circle),
                child: Text(u.initiales, style: AppTheme.display(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.brand)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(u.nomComplet,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                        if (estConducteur) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.brandMuted,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              AppLocalizations.of(context).conducteurLabel,
                              style: AppTheme.sans(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.brand),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(u.role.label, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                  ],
                ),
              ),
              Text(u.telephone, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
            ],
          ),
        );
      },
    );
  }
}
