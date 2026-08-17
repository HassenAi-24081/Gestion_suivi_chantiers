import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/sync_repository.dart';
import '../l10n/app_localizations.dart';
import '../logic/regles_metier.dart';
import '../models/chantier.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import '../widgets/app_form.dart';
import '../widgets/screen_header.dart';
import '../widgets/settings_rows.dart';

/// Écran "Créer une tâche" / "Modifier la tâche" — accessible depuis la
/// page Planning (TachesScreen). Couvre l'ensemble des champs du modèle
/// Tache (lib/models/tache.dart), aligné sur TacheRequest côté backend
/// (chantierId, titre, description, dateDebut, dateFin, avancement,
/// statut, priorité, responsableId). Permet d'assigner un travailleur
/// (Utilisateur) responsable de la tâche via un sélecteur dédié.
///
/// Si [tacheExistante] est fourni, l'écran passe en mode édition : les
/// champs sont pré-remplis et la validation appelle
/// `ApiService.mettreAJourTache` au lieu de `creerTache`. Le chantier n'est
/// alors plus modifiable (le backend ignore de toute façon tout
/// changement de chantier sur une tâche existante — voir
/// TacheService#mettreAJour côté serveur).
class CreerTacheScreen extends StatefulWidget {
  final List<Chantier> chantiers;
  final List<Utilisateur> utilisateurs;

  /// Pré-sélectionne un chantier si l'écran est ouvert depuis le détail
  /// d'un chantier donné.
  final String? chantierIdInitial;

  /// Tâche à modifier — écran en mode édition si renseigné.
  final Tache? tacheExistante;

  const CreerTacheScreen({
    super.key,
    required this.chantiers,
    required this.utilisateurs,
    this.chantierIdInitial,
    this.tacheExistante,
  });

  bool get modeEdition => tacheExistante != null;

  @override
  State<CreerTacheScreen> createState() => _CreerTacheScreenState();
}

class _CreerTacheScreenState extends State<CreerTacheScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titreController;
  late final TextEditingController _descriptionController;

  String? _chantierId;
  DateTime? _dateDebut;
  DateTime? _dateFin;
  double _avancement = 0;
  TacheStatut _statut = TacheStatut.aFaire;
  TachePriorite _priorite = TachePriorite.normale;
  String? _responsableId;
  bool _chargement = false;

  /// Un Admin Entreprise (ni, a fortiori, un Super Admin) n'est pas un rôle
  /// de terrain : il gère l'entreprise mais n'exécute pas lui-même de
  /// tâches de chantier. On l'exclut donc du sélecteur "Travailleur
  /// assigné" — voir aussi la vérification équivalente côté backend
  /// (TacheService#appliquerRequest).
  late final List<Utilisateur> _travailleursAssignables = widget.utilisateurs
      .where((u) =>
          u.role != RoleUtilisateur.adminEntreprise &&
          u.role != RoleUtilisateur.superAdmin)
      .toList();

  @override
  void initState() {
    super.initState();
    final tache = widget.tacheExistante;
    _titreController = TextEditingController(text: tache?.titre ?? '');
    _descriptionController =
        TextEditingController(text: tache?.description ?? '');
    _chantierId = tache?.chantierId ??
        widget.chantierIdInitial ??
        (widget.chantiers.isNotEmpty ? widget.chantiers.first.id : null);
    _dateDebut = tache?.dateDebut;
    _dateFin = tache?.dateFin;
    _avancement = tache?.avancement ?? 0;
    _statut = tache?.statut ?? TacheStatut.aFaire;
    _priorite = tache?.priorite ?? TachePriorite.normale;
    // Si la tâche existante référence un responsable filtré (cas normalement
    // impossible désormais, mais robuste face à d'anciennes données), on
    // repart sur "aucun responsable" plutôt que de planter le dropdown.
    final responsableActuel = tache?.responsableId;
    _responsableId = (responsableActuel != null &&
            responsableActuel.isNotEmpty &&
            _travailleursAssignables.any((u) => u.id == responsableActuel))
        ? responsableActuel
        : null;
  }

  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Chantier actuellement sélectionné dans le formulaire, ou `null` si
  /// aucun ne correspond (ex. liste vide). Utilisé pour borner les
  /// sélecteurs de date et pour valider la plage à l'enregistrement —
  /// voir [_choisirDate] et [_enregistrer].
  Chantier? get _chantierSelectionne {
    for (final c in widget.chantiers) {
      if (c.id == _chantierId) return c;
    }
    return null;
  }

  Future<void> _choisirDate({required bool debut}) async {
    final initiale = (debut ? _dateDebut : _dateFin) ?? DateTime.now();
    final chantier = _chantierSelectionne;
    // Règle §12.4 : une tâche ne peut pas sortir de la période du
    // chantier parent. Quand un chantier est sélectionné, on borne
    // directement le sélecteur à sa plage de dates plutôt que de laisser
    // l'utilisateur choisir une date invalide puis la rejeter après coup.
    final premiereDate = chantier?.dateDebut ?? DateTime(2015);
    final derniereDate = chantier?.dateFin ?? DateTime(2100);
    final initialeBornee = initiale.isBefore(premiereDate)
        ? premiereDate
        : (initiale.isAfter(derniereDate) ? derniereDate : initiale);
    final date = await showDatePicker(
      context: context,
      initialDate: initialeBornee,
      firstDate: premiereDate,
      lastDate: derniereDate,
    );
    if (date == null) return;
    setState(() {
      if (debut) {
        _dateDebut = date;
      } else {
        _dateFin = date;
      }
    });
  }

  Future<void> _enregistrer() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_chantierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.selectSiteError),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }
    if (_dateDebut == null || _dateFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.selectDatesError),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }
    if (_dateFin!.isBefore(_dateDebut!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.endDateAfterStartError),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }
    // Règle §12.4 : la tâche doit rester entièrement dans la période du
    // chantier. Revalidé ici (en plus du bornage du sélecteur dans
    // _choisirDate) car une tâche existante modifiée, ou un changement de
    // chantier après saisie des dates, peut présenter une plage devenue
    // invalide sans passer par le sélecteur.
    final chantierSelectionne = _chantierSelectionne;
    if (chantierSelectionne != null &&
        !ReglesMetier.datesTacheValides(
            _dateDebut!, _dateFin!, chantierSelectionne)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.taskDatesOutsideSiteRangeError),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }

    setState(() => _chargement = true);
    try {
      final tache = Tache(
        id: widget.tacheExistante?.id ?? '',
        chantierId: _chantierId!,
        titre: _titreController.text.trim(),
        description: _descriptionController.text.trim(),
        dateDebut: _dateDebut!,
        dateFin: _dateFin!,
        avancement: _avancement,
        statut: _statut,
        priorite: _priorite,
        responsableId: _responsableId ?? '',
        dependances: widget.tacheExistante?.dependances ?? const [],
      );
      Tache tacheEnregistree = tache;
      if (widget.modeEdition) {
        tacheEnregistree = await SyncRepository.envoyerProgression(
            widget.tacheExistante!.id, tache);
      } else {
        await ApiService.creerTache(tache);
      }
      if (!mounted) return;
      // SyncRepository.envoyerProgression renvoie exactement l'objet passé
      // en argument (même référence) quand l'envoi a été mis en file hors
      // ligne plutôt que confirmé par le serveur — voir sync_repository.dart.
      final horsLigne =
          widget.modeEdition && identical(tacheEnregistree, tache);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(horsLigne
              ? t.offlineSavedMessage
              : (widget.modeEdition
                  ? t.taskUpdatedSuccess
                  : t.taskCreatedSuccess)),
          backgroundColor: horsLigne ? AppColors.offline : AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: AppColors.destructive),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.unexpectedError),
          backgroundColor: AppColors.destructive,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  String _formatDate(DateTime? d, String placeholder) {
    if (d == null) return placeholder;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  InputDecoration _decoration(IconData icon, {String? hintText}) =>
      appFieldDecoration(placeholder: hintText).copyWith(
        prefixIcon: Icon(icon, size: 20, color: AppColors.mutedForeground),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    Chantier? chantierActuel;
    for (final c in widget.chantiers) {
      if (c.id == _chantierId) {
        chantierActuel = c;
        break;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(
          title: widget.modeEdition ? t.editTaskTitle : t.createTaskButton),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.modeEdition ? t.updateTaskIntro : t.createTaskIntro,
                  style: AppTheme.sans(
                      fontSize: 13, color: AppColors.mutedForeground),
                ),
                const SizedBox(height: 24),
                AppField(
                  label: t.siteFieldLabel,
                  child: widget.modeEdition
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                              color: AppColors.muted,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.xl)),
                          child: Row(
                            children: [
                              Icon(Icons.apartment_outlined,
                                  size: 20, color: AppColors.mutedForeground),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: Text(chantierActuel?.nom ?? '—',
                                      style: AppTheme.sans(fontSize: 14))),
                            ],
                          ),
                        )
                      : DropdownButtonFormField<String>(
                          initialValue: _chantierId,
                          style: AppTheme.sans(
                              fontSize: 14, color: AppColors.foreground),
                          decoration: _decoration(Icons.apartment_outlined),
                          items: widget.chantiers
                              .map((c) => DropdownMenuItem(
                                  value: c.id, child: Text(c.nom)))
                              .toList(),
                          onChanged: (v) => setState(() {
                            _chantierId = v;
                            // Changer de chantier peut invalider les dates déjà
                            // saisies (règle §12.4) : on les efface plutôt que
                            // de laisser une plage silencieusement incohérente.
                            final nouveauChantier = _chantierSelectionne;
                            if (nouveauChantier != null) {
                              if (_dateDebut != null &&
                                  (_dateDebut!.isBefore(
                                          nouveauChantier.dateDebut) ||
                                      _dateDebut!
                                          .isAfter(nouveauChantier.dateFin))) {
                                _dateDebut = null;
                              }
                              if (_dateFin != null &&
                                  (_dateFin!.isBefore(
                                          nouveauChantier.dateDebut) ||
                                      _dateFin!
                                          .isAfter(nouveauChantier.dateFin))) {
                                _dateFin = null;
                              }
                            }
                          }),
                          validator: (v) =>
                              v == null ? t.selectSiteRequired : null,
                        ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.taskTitleLabel,
                  child: TextFormField(
                    controller: _titreController,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.task_outlined),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? t.taskTitleRequired
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppField(
                  label: t.descriptionLabel,
                  child: TextFormField(
                    controller: _descriptionController,
                    maxLines: 3,
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: AppField(
                        label: t.startDateLabel,
                        child: InkWell(
                          onTap: () => _choisirDate(debut: true),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          child: InputDecorator(
                            decoration: _decoration(Icons.event_outlined),
                            child: Text(
                                _formatDate(
                                    _dateDebut, t.selectDatePlaceholder),
                                style: AppTheme.sans(fontSize: 14)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppField(
                        label: t.endDateLabel,
                        child: InkWell(
                          onTap: () => _choisirDate(debut: false),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          child: InputDecorator(
                            decoration: _decoration(Icons.event_outlined),
                            child: Text(
                                _formatDate(_dateFin, t.selectDatePlaceholder),
                                style: AppTheme.sans(fontSize: 14)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_chantierSelectionne != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    t.taskDatesMustFitSiteHint(
                        _formatDate(_chantierSelectionne!.dateDebut, ''),
                        _formatDate(_chantierSelectionne!.dateFin, '')),
                    style: AppTheme.sans(
                        fontSize: 11.5, color: AppColors.mutedForeground),
                  ),
                ],
                const SizedBox(height: 16),
                AppField(
                  label: t.statusLabel,
                  child: DropdownButtonFormField<TacheStatut>(
                    initialValue: _statut,
                    style: AppTheme.sans(
                        fontSize: 14, color: AppColors.foreground),
                    decoration: _decoration(Icons.flag_outlined),
                    items: TacheStatut.values
                        .map((s) =>
                            DropdownMenuItem(value: s, child: Text(s.label)))
                        .toList(),
                    onChanged: (v) => setState(() => _statut = v ?? _statut),
                  ),
                ),
                const SizedBox(height: 16),
                Text(t.priorityLabel,
                    style: AppTheme.sans(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ChoiceChips<TachePriorite>(
                  options: TachePriorite.values,
                  value: _priorite,
                  labelOf: (p) => p.label,
                  onChanged: (p) => setState(() => _priorite = p),
                ),
                const SizedBox(height: 20),
                AppField(
                  label: t.assignedWorkerLabel,
                  child: DropdownButtonFormField<String>(
                    initialValue: _responsableId,
                    style: AppTheme.sans(
                        fontSize: 13, color: AppColors.foreground),
                    decoration: _decoration(Icons.person_outline,
                        hintText: t.selectUserPlaceholder),
                    items: _travailleursAssignables
                        .map((u) => DropdownMenuItem(
                            value: u.id,
                            child: Text('${u.nomComplet} — ${u.role.label}')))
                        .toList(),
                    onChanged: (v) => setState(() => _responsableId = v),
                  ),
                ),
                const SizedBox(height: 16),
                Text(t.progressLabel,
                    style: AppTheme.sans(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        value: _avancement,
                        min: 0,
                        max: 100,
                        divisions: 100,
                        activeColor: AppColors.brand,
                        label: _avancement.toInt().toString(),
                        onChanged: (v) => setState(() => _avancement = v),
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        '${_avancement.toInt()}%',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _enregistrer,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(widget.modeEdition
                            ? t.saveChangesButton
                            : t.createTaskButton),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
