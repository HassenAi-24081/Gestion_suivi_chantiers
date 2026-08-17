import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/permissions.dart';
import '../models/photo_chantier.dart';
import '../models/rapport_journalier.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_viewer.dart';
import '../widgets/screen_header.dart';
import 'rapport_journalier_screen.dart';

/// Consultation d'un rapport journalier : affiche son contenu en lecture
/// seule, et propose les actions autorisées pour l'utilisateur connecté :
/// - « Modifier » : chef de chantier (RAPPORTS_CREER), auteur du rapport
///   (ou rôle d'encadrement), et uniquement tant que le rapport n'est pas
///   VALIDE (voir StatutValidationRapport et RapportJournalierService côté
///   backend, qui applique la même règle de façon incontournable).
/// - « Approuver / Demander un complément » : conducteur de travaux
///   (RAPPORTS_VALIDER).
///
/// Ces boutons ne sont qu'un confort d'interface : la décision finale est
/// toujours revérifiée par le backend (@PreAuthorize + règles métier dans
/// RapportJournalierService), donc un appel direct à l'API contournant
/// cet écran serait de toute façon refusé.
class RapportDetailScreen extends StatefulWidget {
  final RapportJournalier rapport;
  final String? nomAuteur;

  const RapportDetailScreen({super.key, required this.rapport, this.nomAuteur});

  @override
  State<RapportDetailScreen> createState() => _RapportDetailScreenState();
}

class _RapportDetailScreenState extends State<RapportDetailScreen> {
  late RapportJournalier _rapport;
  bool _actionEnCours = false;

  bool _chargementPhotos = true;
  List<PhotoChantier> _photos = [];

  @override
  void initState() {
    super.initState();
    _rapport = widget.rapport;
    _chargerPhotos();
  }

  /// Les photos ne sont pas rattachées au rapport lui-même côté modèle
  /// (voir RapportJournalier) mais au chantier, avec un `rapportId` qui
  /// permet de filtrer côté client — même approche que la Galerie photos
  /// (GaleriePhotosScreen), pas d'endpoint dédié "photos d'un rapport".
  Future<void> _chargerPhotos() async {
    try {
      final toutes = await ApiService.fetchPhotosDuChantier(_rapport.chantierId);
      if (!mounted) return;
      setState(() {
        _photos = toutes.where((p) => p.rapportId == _rapport.id).toList();
        _chargementPhotos = false;
      });
    } catch (_) {
      // Échec silencieux : la section photos se contente alors de ne rien
      // afficher plutôt que de bloquer la consultation du reste du rapport.
      if (!mounted) return;
      setState(() => _chargementPhotos = false);
    }
  }

  Utilisateur? get _utilisateur => ApiService.utilisateurCourant;

  bool get _estApprouve => _rapport.statutValidation == StatutValidationRapport.valide;

  bool get _peutModifier =>
      _utilisateur.can(Permission.rapportsCreer) &&
      !_estApprouve &&
      (_utilisateur!.id == _rapport.utilisateurId || _utilisateur.estEncadrement);

  bool get _peutValider => _utilisateur.can(Permission.rapportsValider);

  Future<void> _ouvrirModification() async {
    final modifie = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RapportJournalierScreen(
          chantierId: _rapport.chantierId,
          rapportExistant: _rapport,
        ),
      ),
    );
    if (modifie == true) {
      // Le formulaire ne renvoie pas le rapport mis à jour : on revient à
      // l'écran précédent pour forcer un rechargement depuis le serveur
      // plutôt que d'afficher un état potentiellement obsolète.
      if (mounted) Navigator.of(context).pop(true);
    }
  }

  Future<void> _changerStatut(StatutValidationRapport statut) async {
    final t = AppLocalizations.of(context);
    setState(() => _actionEnCours = true);
    try {
      final miseAJour = await ApiService.validerRapport(_rapport.id, statut);
      if (!mounted) return;
      setState(() => _rapport = miseAJour);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(statut == StatutValidationRapport.valide
              ? t.reportApprovedMessage
              : t.followUpRequestedMessage),
          backgroundColor: AppColors.success,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  IconData get _meteoIcon => switch (_rapport.meteo) {
        'Ensoleillé' => LucideIcons.sun,
        'Nuageux' => LucideIcons.cloud,
        'Pluie' => LucideIcons.cloudRain,
        'Vent de sable' => LucideIcons.wind,
        _ => LucideIcons.sun,
      };

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final r = _rapport;
    final langCode = Localizations.localeOf(context).languageCode;
    final dateLocale = langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(title: DateFormat('EEEE d MMMM yyyy', dateLocale).format(r.date)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StatutPill(statut: r.statutValidation),
                  if (r.signe)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.successMuted, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.verified_outlined, size: 14, color: AppColors.success),
                          const SizedBox(width: 6),
                          Text(t.signedElectronicallyLabel, style: AppTheme.sans(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success)),
                        ],
                      ),
                    ),
                ],
              ),
              if (_estApprouve) ...[
                const SizedBox(height: 12),
                const _LectureSeuleBanner(),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  if (widget.nomAuteur != null) ...[
                    Expanded(child: _Metric(icon: Icons.person_outline, label: t.authorLabel, value: widget.nomAuteur!)),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: _Metric(icon: _meteoIcon, label: t.weatherLabel, value: r.meteo)),
                  const SizedBox(width: 12),
                  Expanded(child: _Metric(icon: LucideIcons.users, label: t.workforcePresentShortLabel, value: '${r.effectif}')),
                ],
              ),
              const SizedBox(height: 24),
              _Section(
                title: t.incidentsLabel,
                child: Text(
                  r.incidents.isNotEmpty ? r.incidents : t.noIncidentReported,
                  style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.5),
                ),
              ),
              const SizedBox(height: 24),
              _Section(
                title: t.observationsLabel,
                child: Text(
                  r.observations.isNotEmpty ? r.observations : t.noObservation,
                  style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.5),
                ),
              ),
              const SizedBox(height: 24),
              _Section(
                title: t.photosTabLabel,
                child: _chargementPhotos
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _photos.isEmpty
                        ? Text(
                            t.noPhotosForReport,
                            style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground, height: 1.5),
                          )
                        : SizedBox(
                            height: 96,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _photos.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, i) {
                                final photo = _photos[i];
                                return GestureDetector(
                                  onTap: () => showPhotoViewer(context, photo.url),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.md),
                                    child: Container(
                                      width: 96,
                                      height: 96,
                                      color: AppColors.secondary,
                                      child: photo.url.isEmpty
                                          ? Icon(LucideIcons.image, color: AppColors.mutedForeground)
                                          : Image.network(
                                              photo.url,
                                              fit: BoxFit.cover,
                                              loadingBuilder: (context, child, progress) {
                                                if (progress == null) return child;
                                                return const Center(
                                                  child: SizedBox(
                                                    width: 18,
                                                    height: 18,
                                                    child: CircularProgressIndicator(strokeWidth: 2),
                                                  ),
                                                );
                                              },
                                              errorBuilder: (context, error, stack) =>
                                                  Icon(Icons.broken_image_outlined, color: AppColors.mutedForeground),
                                            ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ),
              const SizedBox(height: 32),
              if (_peutModifier)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _actionEnCours ? null : _ouvrirModification,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(t.edit),
                  ),
                ),
              if (_peutValider && !_estApprouve) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _actionEnCours ? null : () => _changerStatut(StatutValidationRapport.valide),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(t.approveThisReportButton),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _actionEnCours ? null : () => _changerStatut(StatutValidationRapport.rejete),
                    icon: const Icon(Icons.reply_outlined, size: 18),
                    label: Text(t.requestFollowUpButton),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LectureSeuleBanner extends StatelessWidget {
  const _LectureSeuleBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.successMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 18, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).reportReadOnlyBanner,
              style: AppTheme.sans(fontSize: 12.5, color: AppColors.success, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Metric({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.xl), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.brand),
          const SizedBox(height: 8),
          Text(value, overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 16, fontWeight: FontWeight.w700, height: 1.0)),
          const SizedBox(height: 2),
          Text(label, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: AppTheme.sans(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.mutedForeground, letterSpacing: 1.0)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _StatutPill extends StatelessWidget {
  final StatutValidationRapport statut;
  const _StatutPill({required this.statut});

  @override
  Widget build(BuildContext context) {
    final color = switch (statut) {
      StatutValidationRapport.valide => AppColors.success,
      StatutValidationRapport.rejete => AppColors.destructive,
      StatutValidationRapport.enAttenteValidation => AppColors.warning,
      StatutValidationRapport.brouillon => AppColors.mutedForeground,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
      child: Text(statut.label, style: AppTheme.sans(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}
