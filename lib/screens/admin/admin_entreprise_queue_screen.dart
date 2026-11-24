import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/mock_data.dart';
import '../../l10n/app_localizations.dart';
import '../../models/demande_entreprise.dart';
import '../../theme/app_theme.dart';
import '../../widgets/screen_header.dart';

/// File d'attente de demandes de création d'entreprise — réservée au
/// Super Admin.
///
/// Approuver une demande crée l'Entreprise et un compte ADMIN_ENTREPRISE
/// côté backend, envoie les identifiants temporaires par e-mail au
/// responsable désigné à l'inscription, puis supprime la demande (voir
/// DemandeEntrepriseService). Rejeter une demande la conserve, avec son
/// motif, sans rien créer. À la différence de la maquette de référence,
/// il n'y a pas d'onglets Pending/Approved/Rejected : le backend n'expose
/// que la file d'attente en attente (`fetchDemandesEntrepriseEnAttente`),
/// il n'existe pas d'endpoint listant les demandes déjà traitées.
///
/// Ce module fait partie de l'interface d'administration web : il n'est
/// jamais accessible depuis la navigation normale de l'app mobile (voir
/// AdminHomeScreen, atteint uniquement lorsqu'un Super Admin se connecte).
/// Il est construit avec le même code Flutter que l'app mobile pour
/// l'instant faute d'un projet web séparé dans ce dépôt, mais est pensé
/// pour être déployé en Flutter Web comme interface d'administration
/// distincte le moment venu.
class AdminEntrepriseQueueScreen extends StatefulWidget {
  const AdminEntrepriseQueueScreen({super.key});

  @override
  State<AdminEntrepriseQueueScreen> createState() => _AdminEntrepriseQueueScreenState();
}

class _AdminEntrepriseQueueScreenState extends State<AdminEntrepriseQueueScreen> {
  bool _chargement = true;
  String? _erreur;
  List<DemandeEntreprise> _demandes = [];
  final Set<String> _enTraitement = {};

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
      final demandes = await ApiService.fetchDemandesEntrepriseEnAttente();
      if (!mounted) return;
      setState(() {
        _demandes = demandes;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erreur = AppLocalizations.of(context).loadRequestsError;
        _chargement = false;
      });
    }
  }

  String? get _superAdminId => ApiService.utilisateurCourant?.id;

  Future<void> _approuver(DemandeEntreprise d) async {
    final superAdminId = _superAdminId;
    if (superAdminId == null) return;
    setState(() => _enTraitement.add(d.id));
    try {
      await ApiService.approuverDemandeEntreprise(d.id, superAdminId);
      if (!mounted) return;
      final t = AppLocalizations.of(context);
      setState(() => _demandes.removeWhere((x) => x.id == d.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${t.approvedMessage(d.nomEntreprise)} ${t.credentialsSentTo(d.responsableEmail)}'),
          backgroundColor: AppColors.success,
        ),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _enTraitement.remove(d.id));
    }
  }

  Future<void> _rejeter(DemandeEntreprise d) async {
    final superAdminId = _superAdminId;
    if (superAdminId == null) return;
    final t = AppLocalizations.of(context);
    final motifController = TextEditingController();
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xl)),
        title: Text(t.rejectDialogTitle(d.nomEntreprise), style: AppTheme.display(fontSize: 17)),
        content: TextField(
          controller: motifController,
          decoration: InputDecoration(hintText: t.rejectReasonHint),
          autofocus: true,
          minLines: 2,
          maxLines: 4,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.cancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(motifController.text.trim()),
            child: Text(t.rejectAction, style: TextStyle(color: AppColors.destructive)),
          ),
        ],
      ),
    );
    if (motif == null || motif.isEmpty) return;

    setState(() => _enTraitement.add(d.id));
    try {
      await ApiService.rejeterDemandeEntreprise(d.id, superAdminId, motif);
      if (!mounted) return;
      setState(() => _demandes.removeWhere((x) => x.id == d.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.rejectedMessage(d.nomEntreprise)), backgroundColor: AppColors.destructive),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.destructive),
      );
    } finally {
      if (mounted) setState(() => _enTraitement.remove(d.id));
    }
  }

  Future<void> _ouvrirDocument(DemandeEntreprise d) async {
    final uri = Uri.tryParse(d.documentJustificatifUrl);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).documentOpenError),
          backgroundColor: AppColors.destructive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final dateLocale = Localizations.localeOf(context).languageCode == 'ar'
        ? 'ar'
        : (Localizations.localeOf(context).languageCode == 'en' ? 'en_US' : 'fr_FR');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(
        title: t.queuePageTitle,
        subtitle: t.entreprisesToValidateDesc,
        action: IconButton(
          onPressed: _chargement ? null : _charger,
          icon: Icon(LucideIcons.refreshCw, size: 20, color: AppColors.mutedForeground),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _chargement
            ? const Center(child: CircularProgressIndicator())
            : _erreur != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
                          const SizedBox(height: 16),
                          ElevatedButton(onPressed: _charger, child: Text(t.retry)),
                        ],
                      ),
                    ),
                  )
                : _demandes.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(LucideIcons.inbox, size: 32, color: AppColors.mutedForeground),
                              const SizedBox(height: 12),
                              Text(t.noRequestsPending, style: AppTheme.sans(fontSize: 14, color: AppColors.mutedForeground)),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _charger,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                          itemCount: _demandes.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final d = _demandes[index];
                            final enTraitement = _enTraitement.contains(d.id);
                            return Container(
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
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(color: AppColors.brandMuted, borderRadius: BorderRadius.circular(AppRadius.md)),
                                        child: Icon(LucideIcons.building, size: 20, color: AppColors.brand),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(d.nomEntreprise, overflow: TextOverflow.ellipsis, style: AppTheme.display(fontSize: 15, fontWeight: FontWeight.w700)),
                                            if (d.contactEmail.isNotEmpty)
                                              Text(t.contactWithEmail(d.contactEmail), overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                            if (d.telephone.isNotEmpty)
                                              Text(d.telephone, style: AppTheme.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _DetailLine(icon: LucideIcons.user, text: t.responsableWithName('${d.responsablePrenom} ${d.responsableNom}'.trim())),
                                  _DetailLine(icon: LucideIcons.mail, text: d.responsableEmail),
                                  if (d.responsableNumero.isNotEmpty) _DetailLine(icon: LucideIcons.phone, text: d.responsableNumero),
                                  _DetailLine(
                                    icon: LucideIcons.calendarDays,
                                    text: t.submittedOn(DateFormat('d MMM yyyy, HH:mm', dateLocale).format(d.dateCreation)),
                                  ),
                                  const SizedBox(height: 4),
                                  InkWell(
                                    onTap: () => _ouvrirDocument(d),
                                    child: Row(
                                      children: [
                                        Icon(LucideIcons.fileText, size: 16, color: AppColors.brand),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            d.documentJustificatifNom.isEmpty ? t.viewDocumentLabel : d.documentJustificatifNom,
                                            style: AppTheme.sans(color: AppColors.brand, fontWeight: FontWeight.w600, fontSize: 13, decoration: TextDecoration.underline),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: enTraitement ? null : () => _rejeter(d),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.destructive,
                                            side: BorderSide(color: AppColors.destructive),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                                          ),
                                          child: Text(t.rejectAction),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: enTraitement ? null : () => _approuver(d),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.success,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                                          ),
                                          child: enTraitement
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                                )
                                              : Text(t.approveAction),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _DetailLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.mutedForeground),
          const SizedBox(width: 8),
          Expanded(child: Text(text, overflow: TextOverflow.ellipsis, style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground))),
        ],
      ),
    );
  }
}
