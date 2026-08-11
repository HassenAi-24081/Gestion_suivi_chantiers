import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/sync_repository.dart';
import '../models/chantier.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';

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
    _descriptionController = TextEditingController(text: tache?.description ?? '');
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

  Future<void> _choisirDate({required bool debut}) async {
    final initiale = (debut ? _dateDebut : _dateFin) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initiale,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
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
    if (!_formKey.currentState!.validate()) return;
    if (_chantierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un chantier.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }
    if (_dateDebut == null || _dateFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner les dates de début et de fin.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }
    if (_dateFin!.isBefore(_dateDebut!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La date de fin doit être postérieure à la date de début.'),
          backgroundColor: AppColors.statusDanger,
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
        tacheEnregistree =
            await SyncRepository.envoyerProgression(widget.tacheExistante!.id, tache);
      } else {
        await ApiService.creerTache(tache);
      }
      if (!mounted) return;
      // SyncRepository.envoyerProgression renvoie exactement l'objet passé
      // en argument (même référence) quand l'envoi a été mis en file hors
      // ligne plutôt que confirmé par le serveur — voir sync_repository.dart.
      final horsLigne = widget.modeEdition && identical(tacheEnregistree, tache);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(horsLigne
              ? 'Hors ligne : modification enregistrée localement, elle sera synchronisée automatiquement.'
              : (widget.modeEdition ? 'Tâche modifiée avec succès.' : 'Tâche créée avec succès.')),
          backgroundColor: horsLigne ? AppColors.offline : AppColors.statusOk,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Sélectionner une date';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    Chantier? chantierActuel;
    for (final c in widget.chantiers) {
      if (c.id == _chantierId) {
        chantierActuel = c;
        break;
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.modeEdition ? 'Modifier la tâche' : 'Créer une tâche')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.modeEdition
                    ? 'Mettez à jour les informations de cette tâche.'
                    : 'Renseignez les informations de la nouvelle tâche.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _fieldLabel('Chantier'),
              if (widget.modeEdition)
                InputDecorator(
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.apartment_outlined, size: 20)),
                  child: Text(chantierActuel?.nom ?? '—'),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _chantierId,
                  decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.apartment_outlined, size: 20)),
                  items: widget.chantiers
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nom)))
                      .toList(),
                  onChanged: (v) => setState(() => _chantierId = v),
                  validator: (v) => v == null ? 'Veuillez sélectionner un chantier' : null,
                ),
              const SizedBox(height: 16),
              _fieldLabel('Titre de la tâche'),
              TextFormField(
                controller: _titreController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.task_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le titre de la tâche'
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Description'),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.notes_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Date de début'),
                        InkWell(
                          onTap: () => _choisirDate(debut: true),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.event_outlined, size: 20)),
                            child: Text(_formatDate(_dateDebut)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Date de fin'),
                        InkWell(
                          onTap: () => _choisirDate(debut: false),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.event_outlined, size: 20)),
                            child: Text(_formatDate(_dateFin)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _fieldLabel('Statut'),
              DropdownButtonFormField<TacheStatut>(
                initialValue: _statut,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.flag_outlined, size: 20)),
                items: TacheStatut.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) => setState(() => _statut = v ?? _statut),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Priorité'),
              DropdownButtonFormField<TachePriorite>(
                initialValue: _priorite,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.priority_high_outlined, size: 20)),
                items: TachePriorite.values
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.label)))
                    .toList(),
                onChanged: (v) => setState(() => _priorite = v ?? _priorite),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Travailleur assigné'),
              DropdownButtonFormField<String>(
                initialValue: _responsableId,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline, size: 20),
                  hintText: 'Sélectionner un utilisateur',
                ),
                items: _travailleursAssignables
                    .map((u) => DropdownMenuItem(
                          value: u.id,
                          child: Text('${u.nomComplet} — ${u.role.label}'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _responsableId = v),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Avancement (%)'),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _avancement,
                      min: 0,
                      max: 100,
                      divisions: 100,
                      activeColor: AppColors.orange,
                      label: _avancement.toInt().toString(),
                      onChanged: (v) => setState(() => _avancement = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${_avancement.toInt()}%',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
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
                      : Text(widget.modeEdition ? 'Enregistrer les modifications' : 'Créer la tâche'),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      );
}
