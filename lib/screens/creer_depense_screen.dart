import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/mock_data.dart';
import '../data/storage_service.dart';
import '../l10n/app_localizations.dart';
import '../models/depense.dart';
import '../theme/app_theme.dart';
import '../widgets/app_form.dart';
import '../widgets/screen_header.dart';

/// Valeurs canoniques de [Depense.categorie] envoyées au backend — jamais
/// traduites elles-mêmes (comme `_meteoOptions` dans
/// rapport_journalier_screen.dart), seul leur libellé affiché l'est (voir
/// [_CreerDepenseScreenState._categorieLabel]). `_autre` déclenche un champ
/// libre où l'utilisateur précise le motif exact.
const String _categorieMateriaux = 'Achat de matériaux de construction';
const String _categorieSalaires = 'Salaires des ouvriers';
const String _categorieEquipement = "Achat d'équipement";
const String _categorieTransport = 'Frais de transport';
const String _categorieAutre = 'Autres dépenses liées à la construction';

const List<String> _categorieOptions = [
  _categorieMateriaux,
  _categorieSalaires,
  _categorieEquipement,
  _categorieTransport,
  _categorieAutre,
];

/// Écran "Ajouter une dépense", accessible depuis l'onglet Budget d'un
/// chantier (voir BudgetScreen). Couvre les trois champs demandés :
/// motif/description (catégorie), montant, et justificatif (photo du
/// paiement/facture/reçu, téléversée vers Supabase Storage — voir
/// StorageService, même mécanisme que les photos de rapport journalier).
///
/// La dépense créée passe par `ApiService.creerDepense`, qui envoie
/// `statut: validee` (valeur par défaut du modèle Depense) : elle est donc
/// immédiatement comptabilisée dans le budget réalisé du chantier — voir
/// ChantierIndicateurs#budgetRealise, recalculé côté serveur et rechargé
/// par BudgetScreen au retour de cet écran (`Navigator.pop(true)` déclenche
/// `_charger()`), ce qui met à jour le budget restant automatiquement.
class CreerDepenseScreen extends StatefulWidget {
  final String chantierId;

  const CreerDepenseScreen({super.key, required this.chantierId});

  @override
  State<CreerDepenseScreen> createState() => _CreerDepenseScreenState();
}

class _CreerDepenseScreenState extends State<CreerDepenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _montantController = TextEditingController();
  final _autreMotifController = TextEditingController();

  String _categorie = _categorieOptions.first;

  XFile? _recuFichier;
  String? _recuUrl;
  bool _televersementRecuEnCours = false;
  String? _erreurRecu;

  bool _chargement = false;

  @override
  void dispose() {
    _montantController.dispose();
    _autreMotifController.dispose();
    super.dispose();
  }

  String _categorieLabel(AppLocalizations t, String valeur) => switch (valeur) {
        _categorieMateriaux => t.expenseCategoryMaterials,
        _categorieSalaires => t.expenseCategoryLabor,
        _categorieEquipement => t.expenseCategoryEquipment,
        _categorieTransport => t.expenseCategoryTransport,
        _categorieAutre => t.expenseCategoryOther,
        _ => valeur,
      };

  // ---------------- Justificatif : caméra / galerie / téléversement ----------------

  Future<void> _choisirRecu() async {
    final t = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(t.addPhotoTitle, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            ListTile(
              leading: Icon(LucideIcons.camera, color: AppColors.brand),
              title: Text(t.takePhotoOption, style: AppTheme.sans(fontSize: 14)),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: Icon(LucideIcons.image, color: AppColors.brand),
              title: Text(t.choosePhotoGalleryOption, style: AppTheme.sans(fontSize: 14)),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null) return;

    final XFile? fichier = source == ImageSource.camera
        ? await StorageService.prendrePhoto()
        : await StorageService.choisirPhotoGalerie();
    if (fichier == null) return;

    setState(() {
      _recuFichier = fichier;
      _recuUrl = null;
      _erreurRecu = null;
      _televersementRecuEnCours = true;
    });

    try {
      final url = await StorageService.televerserPhotoChantier(
        fichier,
        chantierId: widget.chantierId,
      );
      if (!mounted) return;
      setState(() {
        _recuUrl = url;
        _televersementRecuEnCours = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _televersementRecuEnCours = false;
        _erreurRecu = AppLocalizations.of(context).uploadFailedError;
      });
    }
  }

  void _retirerRecu() {
    setState(() {
      _recuFichier = null;
      _recuUrl = null;
      _erreurRecu = null;
    });
  }

  // ---------------- Enregistrement ----------------

  Future<void> _enregistrer() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;

    if (_televersementRecuEnCours) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.photosStillUploading)),
      );
      return;
    }

    final utilisateur = ApiService.utilisateurCourant;
    if (utilisateur == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.sessionExpiredError),
          backgroundColor: AppColors.destructive,
        ),
      );
      return;
    }

    // Montant saisi potentiellement avec une virgule décimale (clavier
    // français) : on la normalise avant `double.parse`.
    final montant = double.parse(_montantController.text.trim().replaceAll(',', '.'));
    final categorie = _categorie == _categorieAutre
        ? _autreMotifController.text.trim()
        : _categorie;

    setState(() => _chargement = true);
    try {
      final depense = Depense(
        id: '',
        chantierId: widget.chantierId,
        utilisateurId: utilisateur.id,
        categorie: categorie,
        montant: montant,
        date: DateTime.now(),
        justificatif: _recuUrl,
        statut: StatutDepense.validee,
      );
      await ApiService.creerDepense(depense);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.expenseCreatedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.destructive),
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

  InputDecoration _decoration(IconData icon, {String? hintText}) =>
      appFieldDecoration(placeholder: hintText).copyWith(
        prefixIcon: Icon(icon, size: 20, color: AppColors.mutedForeground),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: t.addExpenseButton),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.addExpenseIntro, style: AppTheme.sans(fontSize: 13, color: AppColors.mutedForeground)),
                const SizedBox(height: 24),
                AppField(
                  label: t.expenseReasonLabel,
                  child: DropdownButtonFormField<String>(
                    initialValue: _categorie,
                    style: AppTheme.sans(fontSize: 14, color: AppColors.foreground),
                    decoration: _decoration(Icons.receipt_long_outlined),
                    items: _categorieOptions
                        .map((c) => DropdownMenuItem(value: c, child: Text(_categorieLabel(t, c))))
                        .toList(),
                    onChanged: (v) => setState(() => _categorie = v ?? _categorie),
                    validator: (v) => (v == null || v.isEmpty) ? t.expenseReasonRequired : null,
                  ),
                ),
                if (_categorie == _categorieAutre) ...[
                  const SizedBox(height: 16),
                  AppField(
                    label: t.expenseReasonOtherLabel,
                    child: TextFormField(
                      controller: _autreMotifController,
                      maxLines: 2,
                      style: AppTheme.sans(fontSize: 14),
                      decoration: _decoration(Icons.notes_outlined),
                      validator: (v) => (v == null || v.trim().isEmpty) ? t.expenseReasonOtherRequired : null,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                AppField(
                  label: t.expenseAmountLabel,
                  child: TextFormField(
                    controller: _montantController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: AppTheme.sans(fontSize: 14),
                    decoration: _decoration(Icons.payments_outlined),
                    validator: (v) {
                      final texte = (v ?? '').trim();
                      if (texte.isEmpty) return t.expenseAmountRequired;
                      final valeur = double.tryParse(texte.replaceAll(',', '.'));
                      if (valeur == null || valeur <= 0) return t.expenseAmountInvalid;
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Text(t.expenseReceiptLabel, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(t.expenseReceiptHint, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                const SizedBox(height: 10),
                _recuBloc(t),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _chargement ? null : _enregistrer,
                    child: _chargement
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(t.createExpenseButton),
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

  Widget _recuBloc(AppLocalizations t) {
    if (_recuFichier == null) {
      return OutlinedButton.icon(
        onPressed: _choisirRecu,
        icon: Icon(LucideIcons.camera, size: 18),
        label: Text(t.addReceiptButton),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          side: BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              width: 52,
              height: 52,
              child: kIsWeb
                  ? Image.network(_recuFichier!.path, fit: BoxFit.cover)
                  : Image.file(File(_recuFichier!.path), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_televersementRecuEnCours)
                  Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.brand),
                      ),
                      const SizedBox(width: 8),
                      Text(t.photosStillUploading, style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground)),
                    ],
                  )
                else if (_erreurRecu != null)
                  Text(_erreurRecu!, style: AppTheme.sans(fontSize: 12.5, color: AppColors.destructive))
                else
                  Row(
                    children: [
                      Icon(LucideIcons.circleCheck, size: 14, color: AppColors.success),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(t.expenseReceiptLabel, style: AppTheme.sans(fontSize: 12.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _choisirRecu,
                  child: Text(t.changeReceiptButton, style: AppTheme.sans(fontSize: 12.5, color: AppColors.brand, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _retirerRecu,
            icon: Icon(Icons.delete_outline, size: 18, color: AppColors.mutedForeground),
            tooltip: t.removeReceiptButton,
          ),
        ],
      ),
    );
  }
}
