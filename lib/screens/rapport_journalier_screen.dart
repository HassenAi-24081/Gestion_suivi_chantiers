import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/mock_data.dart';
import '../data/storage_service.dart';
import '../data/sync_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/rapport_journalier.dart';
import '../theme/app_theme.dart';
import '../widgets/app_form.dart';
import '../widgets/settings_rows.dart';
import '../widgets/sync_banner.dart';

/// Photo sélectionnée en étape 3 : soit en cours de téléversement, soit
/// déjà envoyée sur Supabase Storage (`url` renseignée), soit — hors
/// ligne — conservée localement en attendant le retour du réseau
/// (`capture?.cheminLocal` renseigné, `horsLigne` = true). `erreur` ne
/// concerne que les échecs qui ne sont *pas* dus à la connectivité (fichier
/// invalide, quota dépassé…), toujours affichés comme une vraie erreur.
class _PhotoEnCours {
  final XFile fichier;
  bool enCours;
  PhotoCapturee? capture;
  bool horsLigne;
  String? erreur;

  _PhotoEnCours({required this.fichier})
      : enCours = true,
        capture = null,
        horsLigne = false;
}

/// Formulaire guidé en étapes — objectif annoncé dans le concept :
/// saisie complète en moins de 5 minutes, signature électronique.
///
/// Utilisé pour deux cas :
/// - Création (`rapportExistant` null) → POST /api/rapports.
/// - Modification (`rapportExistant` fourni) → PUT /api/rapports/{id}.
///   Le backend refuse toute modification si le rapport est déjà VALIDE
///   (§ règle de gestion : un rapport approuvé est en lecture seule) ; on
///   vérifie aussi côté client dès l'ouverture pour ne pas laisser
///   l'utilisateur remplir un formulaire pour rien.
///
/// Les photos sont téléversées vers Supabase Storage puis rattachées au
/// rapport via POST /api/photos (voir StorageService, ApiService).
class RapportJournalierScreen extends StatefulWidget {
  final String chantierId;
  final RapportJournalier? rapportExistant;

  const RapportJournalierScreen({
    super.key,
    required this.chantierId,
    this.rapportExistant,
  });

  bool get estModification => rapportExistant != null;

  @override
  State<RapportJournalierScreen> createState() => _RapportJournalierScreenState();
}

class _RapportJournalierScreenState extends State<RapportJournalierScreen> {
  int _step = 0;
  late String _meteo;
  late double _effectif;
  late final TextEditingController _incidentsController;
  late final TextEditingController _observationsController;
  late bool _signe;
  final List<Offset> _signaturePoints = [];

  final List<_PhotoEnCours> _photos = [];
  bool _envoiEnCours = false;

  static const _meteoOptions = ['Ensoleillé', 'Nuageux', 'Pluie', 'Vent de sable'];
  static const _meteoIcons = {
    'Ensoleillé': LucideIcons.sun,
    'Nuageux': LucideIcons.cloud,
    'Pluie': LucideIcons.cloudRain,
    'Vent de sable': LucideIcons.wind,
  };

  /// Les valeurs de [_meteoOptions] sont les valeurs canoniques stockées
  /// côté serveur (comparées à `r.meteo`) : on ne les traduit donc jamais
  /// elles-mêmes, seul leur libellé affiché est localisé.
  String _meteoLabel(AppLocalizations t, String valeur) => switch (valeur) {
        'Ensoleillé' => t.weatherSunny,
        'Nuageux' => t.weatherCloudy,
        'Pluie' => t.weatherRain,
        'Vent de sable' => t.weatherSandstorm,
        _ => valeur,
      };

  @override
  void initState() {
    super.initState();
    final r = widget.rapportExistant;
    _meteo = r != null && _meteoOptions.contains(r.meteo) ? r.meteo : _meteoOptions.first;
    _effectif = (r?.effectif ?? 20).toDouble();
    _incidentsController = TextEditingController(text: r?.incidents ?? '');
    _observationsController = TextEditingController(text: r?.observations ?? '');
    _signe = r?.signe ?? false;

    // Garde-fou côté client : un rapport approuvé est en lecture seule.
    // Le backend le refuserait de toute façon, mais autant éviter de
    // laisser l'utilisateur remplir un formulaire voué à être rejeté.
    if (r != null && r.statutValidation == StatutValidationRapport.valide) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pop(false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).reportApprovedReadOnly),
            backgroundColor: AppColors.destructive,
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _incidentsController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 3) {
      setState(() => _step++);
    } else {
      _envoyer();
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() => _step--);
    } else {
      Navigator.of(context).pop(false);
    }
  }

  // ---------------- Photos : caméra / galerie / téléversement ----------------

  Future<void> _ajouterPhoto() async {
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

    final entree = _PhotoEnCours(fichier: fichier);
    setState(() => _photos.add(entree));

    try {
      final capture = await SyncRepository.capturerPhoto(
        fichier: fichier,
        chantierId: widget.chantierId,
      );
      if (!mounted) return;
      setState(() {
        entree.enCours = false;
        entree.capture = capture;
        entree.horsLigne = capture.url == null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        entree.enCours = false;
        entree.erreur = AppLocalizations.of(context).uploadFailedError;
      });
    }
  }

  void _supprimerPhoto(_PhotoEnCours p) {
    setState(() => _photos.remove(p));
  }

  // ---------------- Envoi du rapport ----------------

  Future<void> _envoyer() async {
    final t = AppLocalizations.of(context);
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

    if (_photos.any((p) => p.enCours)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.photosStillUploading),
        ),
      );
      return;
    }

    setState(() => _envoiEnCours = true);
    try {
      final existant = widget.rapportExistant;
      final rapport = RapportJournalier(
        id: existant?.id ?? '',
        chantierId: widget.chantierId,
        utilisateurId: existant?.utilisateurId ?? utilisateur.id,
        date: existant?.date ?? DateTime.now(),
        meteo: _meteo,
        effectif: _effectif.toInt(),
        incidents: _incidentsController.text.trim(),
        observations: _observationsController.text.trim(),
        signe: _signe,
        statutSync: SyncStatus.synced,
        statutValidation: existant?.statutValidation ?? StatutValidationRapport.brouillon,
        avancementDuJour: existant?.avancementDuJour ?? 0,
      );

      final rapportEnregistre = await SyncRepository.envoyerRapport(
        rapport,
        modification: widget.estModification,
      );

      // Rattache chaque photo (déjà téléversée en ligne, ou différée hors
      // ligne) au rapport — SyncRepository choisit la bonne stratégie pour
      // chacune, y compris si le rapport lui-même n'est pas encore
      // synchronisé (id local, résolu plus tard par SyncService).
      for (final p in _photos) {
        final capture = p.capture;
        if (capture == null) continue; // téléversement encore en cours ou en erreur
        await SyncRepository.enregistrerPhoto(
          capture: capture,
          chantierId: widget.chantierId,
          rapportId: rapportEnregistre.id,
        );
      }

      if (!mounted) return;
      final horsLigne = rapportEnregistre.statutSync == SyncStatus.offline;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(horsLigne
              ? t.offlineReportSaved
              : (widget.estModification ? t.reportUpdatedSuccess : t.reportSavedSuccess)),
          backgroundColor: horsLigne ? AppColors.offline : AppColors.success,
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
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final steps = [
      t.weatherWorkforceStepTitle,
      t.incidentsObservationsStepTitle,
      t.progressPhotosStepTitle,
      t.eSignatureStepTitle,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: AppColors.background, border: Border(bottom: BorderSide(color: AppColors.border))),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _envoiEnCours ? null : _back,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle),
                      child: Icon(LucideIcons.arrowLeft, size: 20, color: AppColors.foreground),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.stepXofY('${_step + 1}', '${steps.length}'),
                            style: AppTheme.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.mutedForeground)),
                        Text(steps[_step], style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const LiveSyncBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: List.generate(steps.length, (i) {
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == steps.length - 1 ? 0 : 6),
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(color: i <= _step ? AppColors.brand : AppColors.muted, borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                  );
                }),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: _buildStep(),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _envoiEnCours ? null : () => setState(() => _step--),
                          child: Text(t.previousButton),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: (_envoiEnCours || (_step == 3 && !_signe)) ? null : _next,
                        child: _envoiEnCours
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                              )
                            : Text(_step < 3
                                ? t.continueButton
                                : (widget.estModification ? t.saveChangesButton : t.validateAndSignButton)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    final t = AppLocalizations.of(context);
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.weatherConditionsLabel, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            ChoiceChips<String>(
              options: _meteoOptions,
              value: _meteo,
              labelOf: (m) => _meteoLabel(t, m),
              iconOf: (m) => _meteoIcons[m]!,
              onChanged: (m) => setState(() => _meteo = m),
            ),
            const SizedBox(height: 28),
            Text(t.workforcePresentLabel, style: AppTheme.sans(fontSize: 14, fontWeight: FontWeight.w600)),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _effectif,
                    min: 0,
                    max: 60,
                    divisions: 60,
                    activeColor: AppColors.brand,
                    label: _effectif.toInt().toString(),
                    onChanged: (v) => setState(() => _effectif = v),
                  ),
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    _effectif.toInt().toString(),
                    textAlign: TextAlign.center,
                    style: AppTheme.display(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ],
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppField(
              label: t.incidentsLabel,
              child: TextField(
                controller: _incidentsController,
                maxLines: 4,
                style: AppTheme.sans(fontSize: 14),
                decoration: appFieldDecoration(placeholder: t.incidentsHint),
              ),
            ),
            const SizedBox(height: 20),
            AppField(
              label: t.observationsLabel,
              child: TextField(
                controller: _observationsController,
                maxLines: 4,
                style: AppTheme.sans(fontSize: 14),
                decoration: appFieldDecoration(placeholder: t.observationsHint),
              ),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  Icon(LucideIcons.camera, size: 20, color: AppColors.brand),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t.photoInstructions, style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                ..._photos.map(_photoThumb),
                DottedAddTile(onTap: _ajouterPhoto),
              ],
            ),
            const SizedBox(height: 8),
            Text('${_photos.length} ${t.itemPlural}', style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
          ],
        );
      case 3:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  Icon(LucideIcons.penLine, size: 20, color: AppColors.brand),
                  const SizedBox(width: 12),
                  Expanded(child: Text(t.signToValidate, style: AppTheme.sans(fontSize: 13.5, color: AppColors.mutedForeground))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.border, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _signaturePoints.add(details.localPosition);
                    _signe = true;
                  });
                },
                onPanEnd: (_) => setState(() => _signaturePoints.add(Offset.infinite)),
                child: CustomPaint(
                  painter: _SignaturePainter(points: _signaturePoints),
                  child: Container(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _signe ? t.signatureSaved : t.traceSignatureAbove,
                  style: AppTheme.sans(fontSize: 13, fontWeight: FontWeight.w500, color: _signe ? AppColors.success : AppColors.mutedForeground),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _signaturePoints.clear();
                    _signe = false;
                  }),
                  child: Text(t.eraseButton),
                ),
              ],
            ),
          ],
        );
    }
  }

  Widget _photoThumb(_PhotoEnCours p) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Image.file(
            File(p.fichier.path),
            fit: BoxFit.cover,
          ),
        ),
        if (p.enCours)
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              ),
            ),
          ),
        if (p.horsLigne)
          Container(
            decoration: BoxDecoration(
              color: AppColors.offline.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Center(
              child: Icon(Icons.cloud_off_rounded, color: Colors.white, size: 20),
            ),
          ),
        if (p.erreur != null)
          Container(
            decoration: BoxDecoration(
              color: AppColors.destructive.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Center(
              child: Icon(Icons.error_outline, color: Colors.white, size: 20),
            ),
          ),
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: () => _supprimerPhoto(p),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class DottedAddTile extends StatelessWidget {
  final VoidCallback onTap;
  const DottedAddTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.brand, width: 2),
        ),
        child: Icon(LucideIcons.camera, color: AppColors.brand),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<Offset> points;
  _SignaturePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4F46E5)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != Offset.infinite && points[i + 1] != Offset.infinite) {
        canvas.drawLine(points[i], points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
