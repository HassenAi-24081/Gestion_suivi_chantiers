import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/mock_data.dart';
import '../data/storage_service.dart';
import '../data/sync_repository.dart';
import '../models/rapport_journalier.dart';
import '../theme/app_theme.dart';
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

  _PhotoEnCours({required this.fichier, this.enCours = true, this.capture, this.horsLigne = false});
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
          const SnackBar(
            content: Text('Ce rapport a été approuvé : il est en lecture seule.'),
            backgroundColor: AppColors.statusDanger,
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

  // ---------------- Photos : caméra / galerie / téléversement ----------------

  Future<void> _ajouterPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppColors.radiusLg)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Ajouter une photo',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: AppColors.navy),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: AppColors.navy),
              title: const Text('Choisir dans la galerie'),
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
        entree.erreur = 'Échec du téléversement';
      });
    }
  }

  void _supprimerPhoto(_PhotoEnCours p) {
    setState(() => _photos.remove(p));
  }

  // ---------------- Envoi du rapport ----------------

  Future<void> _envoyer() async {
    final utilisateur = ApiService.utilisateurCourant;
    if (utilisateur == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session expirée, veuillez vous reconnecter.'),
          backgroundColor: AppColors.statusDanger,
        ),
      );
      return;
    }

    if (_photos.any((p) => p.enCours)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Le téléversement des photos est encore en cours…'),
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
              ? 'Hors ligne : rapport enregistré localement, il sera synchronisé automatiquement.'
              : (widget.estModification
                  ? 'Rapport mis à jour avec succès.'
                  : 'Rapport enregistré avec succès.')),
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
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.estModification ? 'Modifier le rapport' : 'Rapport journalier'),
      ),
      body: Column(
        children: [
          const LiveSyncBanner(),
          LinearProgressIndicator(
            value: (_step + 1) / 4,
            backgroundColor: AppColors.divider,
            valueColor: const AlwaysStoppedAnimation(AppColors.orange),
            minHeight: 4,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: _buildStep(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _envoiEnCours ? null : () => setState(() => _step--),
                        child: const Text('Précédent'),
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
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.4, color: Colors.white),
                            )
                          : Text(_step < 3
                              ? 'Continuer'
                              : (widget.estModification ? 'Enregistrer les modifications' : 'Valider et signer')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _StepWrapper(
          title: 'Météo & effectif',
          subtitle: 'Étape 1 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Conditions météo', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: _meteoOptions.map((m) {
                  return ChoiceChip(
                    label: Text(m),
                    selected: _meteo == m,
                    onSelected: (_) => setState(() => _meteo = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              const Text('Effectif présent sur le chantier', style: TextStyle(fontWeight: FontWeight.w600)),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _effectif,
                      min: 0,
                      max: 60,
                      divisions: 60,
                      activeColor: AppColors.orange,
                      label: _effectif.toInt().toString(),
                      onChanged: (v) => setState(() => _effectif = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _effectif.toInt().toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      case 1:
        return _StepWrapper(
          title: 'Incidents & observations',
          subtitle: 'Étape 2 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Incidents', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _incidentsController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Décrire tout incident, arrêt de travail ou remarque particulière (facultatif)…',
                ),
              ),
              const SizedBox(height: 20),
              const Text('Observations', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _observationsController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Observations générales sur la journée (facultatif)…',
                ),
              ),
            ],
          ),
        );
      case 2:
        return _StepWrapper(
          title: 'Photos d\'avancement',
          subtitle: 'Étape 3 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Prenez une photo avec l\'appareil ou choisissez-en une dans la galerie. Elle sera téléversée immédiatement.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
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
            ],
          ),
        );
      case 3:
      default:
        return _StepWrapper(
          title: 'Signature électronique',
          subtitle: 'Étape 4 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Signez pour valider le rapport du jour.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                  border: Border.all(color: AppColors.divider),
                ),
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
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _signe ? 'Signature enregistrée' : 'Tracez votre signature ci-dessus',
                    style: TextStyle(
                      fontSize: 12,
                      color: _signe ? AppColors.statusOk : AppColors.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _signaturePoints.clear();
                      _signe = false;
                    }),
                    child: const Text('Effacer'),
                  ),
                ],
              ),
            ],
          ),
        );
    }
  }

  Widget _photoThumb(_PhotoEnCours p) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(p.fichier.path),
            fit: BoxFit.cover,
          ),
        ),
        if (p.enCours)
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(10),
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
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Icon(Icons.cloud_off_rounded, color: Colors.white, size: 20),
            ),
          ),
        if (p.erreur != null)
          Container(
            decoration: BoxDecoration(
              color: AppColors.statusDanger.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.orange, style: BorderStyle.solid),
        ),
        child: const Icon(Icons.add_a_photo_outlined, color: AppColors.orange),
      ),
    );
  }
}

class _StepWrapper extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _StepWrapper({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          child,
        ],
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
      ..color = AppColors.navy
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
