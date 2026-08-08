import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/chantier.dart';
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
    if (!_formKey.currentState!.validate()) return;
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
          content:
              Text('La date de fin doit être postérieure à la date de début.'),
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
      );
      await ApiService.creerChantier(chantier);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chantier créé avec succès.'),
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
        const SnackBar(
          content: Text(
              'Impossible de contacter le serveur. Vérifiez votre connexion.'),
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Créer un chantier')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Renseignez les informations du nouveau chantier.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _fieldLabel('Nom du chantier'),
              TextFormField(
                controller: _nomController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.apartment_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Veuillez saisir le nom du chantier'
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
              _fieldLabel('Adresse'),
              TextFormField(
                controller: _adresseController,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_on_outlined, size: 20)),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? "Veuillez saisir l'adresse"
                    : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _fieldLabel('Latitude'),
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
                        _fieldLabel('Longitude'),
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
              _fieldLabel('Budget (MRU)'),
              TextFormField(
                controller: _budgetController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.payments_outlined, size: 20)),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Veuillez saisir le budget';
                  }
                  final n = double.tryParse(v.trim());
                  if (n == null || n < 0) return 'Budget invalide';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel('Statut'),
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
              _fieldLabel('Seuil alerte budget (%)'),
              TextFormField(
                controller: _seuilAlerteController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.warning_amber_outlined, size: 20),
                  helperText:
                      "Pourcentage du budget déclenchant une alerte (ex. 80)",
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = double.tryParse(v.trim());
                  if (n == null || n < 0 || n > 100) {
                    return 'Doit être compris entre 0 et 100';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel('Tolérance de retard (points %)'),
              TextFormField(
                controller: _toleranceRetardController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.schedule_outlined, size: 20),
                  helperText:
                      "Écart toléré avant déclenchement d'une alerte de retard",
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
                      : const Text('Créer le chantier'),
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
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 0.3,
          ),
        ),
      );
}
