import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/chantier.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';

/// Écran "Créer un chantier" — formulaire de création d'un nouveau
/// chantier, couvrant l'ensemble des champs du modèle Chantier
/// (lib/models/chantier.dart), aligné sur ChantierRequest côté backend
/// (nom, description, adresse, latitude, longitude, dateDebut, dateFin,
/// budget, statut, seuilAlerteBudget, toleranceRetard).
class CreerChantierScreen extends StatefulWidget {
  const CreerChantierScreen({super.key});

  @override
  State<CreerChantierScreen> createState() => _CreerChantierScreenState();
}

class _CreerChantierScreenState extends State<CreerChantierScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _adresseController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _budgetController = TextEditingController();
  final _seuilAlerteController = TextEditingController(text: '80');
  final _toleranceRetardController = TextEditingController(text: '5');

  DateTime? _dateDebut;
  DateTime? _dateFin;
  ChantierStatut _statut = ChantierStatut.planifie;
  bool _chargement = false;

  /// Conducteurs de travaux disponibles pour affectation — le champ est
  /// obligatoire à la création (voir ChantierRequest#conducteurId côté
  /// backend), donc chargé dès l'ouverture de l'écran, avant toute saisie.
  List<Utilisateur> _conducteurs = [];
  Utilisateur? _conducteurSelectionne;

  /// Clients (rôle CLIENT) pouvant être rattachés au chantier — champ
  /// optionnel, distinct du conducteur. Il n'existe pas de colonne
  /// "client" sur Chantier côté backend : rattacher un client à un
  /// chantier passe par la même relation d'équipe (Chantier#equipe /
  /// ChantierRequest#equipeIds) que pour le Chef de chantier ou
  /// l'Ingénieur — c'est d'ailleurs ce qui détermine, une fois le
  /// chantier créé, quels chantiers ce client verra dans l'application
  /// (voir ChantierService#estAffecteAuChantier côté serveur). Un seul
  /// client est proposé ici (dropdown, comme le conducteur) car un
  /// chantier a en pratique un client commanditaire.
  List<Utilisateur> _clients = [];
  Utilisateur? _clientSelectionne;

  /// Candidats à l'équipe (chef de chantier / ingénieur) — distincts du
  /// conducteur, qui est un champ à part (Chantier#conducteur) et ne doit
  /// donc pas être re-proposé ici. Champ optionnel, contrairement au
  /// conducteur : un chantier peut être créé sans équipe assignée
  /// d'emblée, des membres pourront toujours être rattachés plus tard via
  /// l'affectation automatique à la création d'une tâche (voir
  /// TacheService#ajouterAEquipeSiAbsent côté backend).
  List<Utilisateur> _equipeCandidats = [];
  final Set<String> _equipeSelectionnee = {};

  bool _chargementEquipe = true;
  String? _erreurEquipe;

  @override
  void initState() {
    super.initState();
    _chargerEquipe();
  }

  Future<void> _chargerEquipe() async {
    setState(() {
      _chargementEquipe = true;
      _erreurEquipe = null;
    });
    try {
      final equipe = await ApiService.fetchEquipe();
      final conducteurs = equipe
          .where((u) => u.role == RoleUtilisateur.conducteur)
          .toList();
      final clients =
          equipe.where((u) => u.role == RoleUtilisateur.client).toList();
      final candidats = equipe
          .where((u) =>
              u.role == RoleUtilisateur.ingenieur ||
              u.role == RoleUtilisateur.chefChantier)
          .toList();
      if (!mounted) return;
      setState(() {
        _conducteurs = conducteurs;
        _clients = clients;
        _equipeCandidats = candidats;
        _chargementEquipe = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreurEquipe =
            e is ApiException ? e.message : AppLocalizations.of(context).serverContactError;
        _chargementEquipe = false;
      });
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _descriptionController.dispose();
    _adresseController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _budgetController.dispose();
    _seuilAlerteController.dispose();
    _toleranceRetardController.dispose();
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

  Future<void> _creerChantier() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_dateDebut == null || _dateFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.selectDatesError),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }
    if (_dateFin!.isBefore(_dateDebut!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.endDateAfterStartError),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }
    if (_conducteurSelectionne == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.conducteurRequired),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }

    setState(() => _chargement = true);
    try {
      final chantier = Chantier(
        id: '',
        nom: _nomController.text.trim(),
        description: _descriptionController.text.trim(),
        adresse: _adresseController.text.trim(),
        latitude: double.tryParse(_latitudeController.text.trim()) ?? 0,
        longitude: double.tryParse(_longitudeController.text.trim()) ?? 0,
        dateDebut: _dateDebut!,
        dateFin: _dateFin!,
        budget: double.parse(_budgetController.text.trim()),
        statut: _statut,
        seuilAlerteBudget:
            (double.tryParse(_seuilAlerteController.text.trim()) ?? 80) / 100,
        toleranceRetard:
            double.tryParse(_toleranceRetardController.text.trim()) ?? 5,
        conducteurId: _conducteurSelectionne!.id,
      );
      await ApiService.creerChantier(
        chantier,
        equipeIds: [
          ..._equipeSelectionnee,
          if (_clientSelectionne != null) _clientSelectionne!.id,
        ],
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.siteCreatedSuccess),
          backgroundColor: AppColors.statusOk,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.serverContactError),
          backgroundColor: AppColors.statusDanger,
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

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.createSiteButton)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.createSiteIntro,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _fieldLabel(t.siteNameLabel),
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.apartment_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? t.siteNameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.descriptionLabel),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.notes_outlined, size: 20)),
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.addressLabel),
              TextFormField(
                controller: _adresseController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? t.addressRequired
                    : null,
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.conducteurLabel),
              if (_chargementEquipe)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                )
              else if (_erreurEquipe != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_erreurEquipe!,
                        style: TextStyle(
                            color: AppColors.statusDanger, fontSize: 12)),
                    TextButton(
                        onPressed: _chargerEquipe, child: Text(t.retry)),
                  ],
                )
              else if (_conducteurs.isEmpty)
                Text(t.noConducteurAvailable,
                    style: TextStyle(
                        color: AppColors.statusDanger, fontSize: 12))
              else
                DropdownButtonFormField<Utilisateur>(
                  initialValue: _conducteurSelectionne,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.engineering_outlined, size: 20),
                    hintText: t.selectConducteurPlaceholder,
                  ),
                  items: _conducteurs
                      .map((u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.nomComplet),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _conducteurSelectionne = v),
                  validator: (v) =>
                      v == null ? t.conducteurRequired : null,
                ),
              const SizedBox(height: 16),
              // Client (rôle CLIENT) — optionnel, contrairement au
              // conducteur : un chantier peut être créé avant qu'un
              // compte client n'existe, et rattaché plus tard via
              // "Modifier le chantier". Masqué pendant le
              // chargement/erreur (déjà signalés ci-dessus) et s'il n'y a
              // simplement aucun client disponible dans l'entreprise.
              if (!_chargementEquipe &&
                  _erreurEquipe == null &&
                  _clients.isNotEmpty) ...[
                _fieldLabel(t.clientLabel),
                DropdownButtonFormField<Utilisateur>(
                  initialValue: _clientSelectionne,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person_outline, size: 20),
                    hintText: t.selectClientPlaceholder,
                  ),
                  items: _clients
                      .map((u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.nomComplet),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _clientSelectionne = v),
                ),
                const SizedBox(height: 16),
              ],
              // Équipe (chef de chantier / ingénieur) — optionnelle, à la
              // différence du conducteur : voir _equipeCandidats. Masquée
              // pendant le chargement/erreur (déjà signalés ci-dessus par
              // le bloc conducteur, chargés par le même appel réseau) et
              // s'il n'y a simplement aucun candidat disponible.
              if (!_chargementEquipe &&
                  _erreurEquipe == null &&
                  _equipeCandidats.isNotEmpty) ...[
                _fieldLabel(t.teamTabLabel),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      for (final u in _equipeCandidats)
                        CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _equipeSelectionnee.contains(u.id),
                          title: Text(u.nomComplet),
                          subtitle: Text(u.role.label),
                          onChanged: (checked) => setState(() {
                            if (checked ?? false) {
                              _equipeSelectionnee.add(u.id);
                            } else {
                              _equipeSelectionnee.remove(u.id);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel(t.latitudeLabel),
                        TextFormField(
                          controller: _latitudeController,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                                  decimal: true, signed: true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel(t.longitudeLabel),
                        TextFormField(
                          controller: _longitudeController,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                                  decimal: true, signed: true),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel(t.startDateLabel),
                        InkWell(
                          onTap: () => _choisirDate(debut: true),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.event_outlined, size: 20)),
                            child: Text(_formatDate(_dateDebut, t.selectDatePlaceholder)),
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
                        _fieldLabel(t.endDateLabel),
                        InkWell(
                          onTap: () => _choisirDate(debut: false),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.event_outlined, size: 20)),
                            child: Text(_formatDate(_dateFin, t.selectDatePlaceholder)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.budgetLabel),
              TextFormField(
                controller: _budgetController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.payments_outlined, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return t.budgetRequired;
                  }
                  final n = double.tryParse(v.trim());
                  if (n == null || n < 0) return t.invalidBudget;
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.statusLabel),
              DropdownButtonFormField<ChantierStatut>(
                initialValue: _statut,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.flag_outlined, size: 20)),
                items: ChantierStatut.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) => setState(() => _statut = v ?? _statut),
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.alertThresholdLabel),
              TextFormField(
                controller: _seuilAlerteController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.warning_amber_outlined, size: 20),
                  helperText: t.alertThresholdHelper,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = double.tryParse(v.trim());
                  if (n == null || n < 0 || n > 100) {
                    return t.percentRangeError;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel(t.delayToleranceLabel),
              TextFormField(
                controller: _toleranceRetardController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.schedule_outlined, size: 20),
                  helperText: t.delayToleranceHelper,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _chargement ? null : _creerChantier,
                  child: _chargement
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : Text(t.createSiteSubmitButton),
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
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      );
}
