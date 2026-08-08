import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/mock_data.dart';
import '../../models/demande_entreprise.dart';
import '../../theme/app_theme.dart';

/// File d'attente de demandes de création d'entreprise — réservée au
/// Super Admin.
///
/// Approuver une demande crée l'Entreprise et un compte ADMIN_ENTREPRISE
/// côté backend, envoie les identifiants temporaires par e-mail au
/// responsable désigné à l'inscription, puis supprime la demande (voir
/// DemandeEntrepriseService). Rejeter une demande la conserve, avec son
/// motif, sans rien créer.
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
        _erreur = 'Impossible de charger les demandes en attente.';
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
      setState(() => _demandes.removeWhere((x) => x.id == d.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${d.nomEntreprise} approuvée. Identifiants envoyés à ${d.responsableEmail}.'),
          backgroundColor: AppColors.statusOk,
        ),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.statusDanger),
      );
    } finally {
      if (mounted) setState(() => _enTraitement.remove(d.id));
    }
  }

  Future<void> _rejeter(DemandeEntreprise d) async {
    final superAdminId = _superAdminId;
    if (superAdminId == null) return;
    final motifController = TextEditingController();
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Rejeter ${d.nomEntreprise}'),
        content: TextField(
          controller: motifController,
          decoration: const InputDecoration(hintText: 'Motif du rejet'),
          autofocus: true,
          minLines: 2,
          maxLines: 4,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(motifController.text.trim()),
            child: const Text('Rejeter'),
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
        SnackBar(content: Text('${d.nomEntreprise} rejetée.'), backgroundColor: AppColors.statusDanger),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.statusDanger),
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
        const SnackBar(
          content: Text("Impossible d'ouvrir le document."),
          backgroundColor: AppColors.statusDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Demandes d\'entreprise à traiter'),
        actions: [
          IconButton(onPressed: _chargement ? null : _charger, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_erreur!, textAlign: TextAlign.center),
                  ),
                )
              : _demandes.isEmpty
                  ? const Center(
                      child: Text(
                        "Aucune demande en attente d'approbation.",
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _charger,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _demandes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final d = _demandes[index];
                          final enTraitement = _enTraitement.contains(d.id);
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.nomEntreprise,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                ),
                                const SizedBox(height: 4),
                                if (d.contactEmail.isNotEmpty)
                                  Text('Contact : ${d.contactEmail}',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                                if (d.telephone.isNotEmpty)
                                  Text(d.telephone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                                const SizedBox(height: 6),
                                Text(
                                  'Responsable : ${d.responsablePrenom} ${d.responsableNom}'.trim(),
                                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  d.responsableEmail,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                                ),
                                if (d.responsableNumero.isNotEmpty)
                                  Text(d.responsableNumero, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                                const SizedBox(height: 8),
                                Text(
                                  'Soumis le ${DateFormat('d MMM yyyy à HH:mm', 'fr_FR').format(d.dateCreation)}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap: () => _ouvrirDocument(d),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.description_outlined, size: 18, color: AppColors.navy),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          d.documentJustificatifNom.isEmpty
                                              ? 'Voir le document justificatif'
                                              : d.documentJustificatifNom,
                                          style: const TextStyle(
                                            color: AppColors.navy,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                            decoration: TextDecoration.underline,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: enTraitement ? null : () => _rejeter(d),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.statusDanger,
                                          side: const BorderSide(color: AppColors.statusDanger),
                                        ),
                                        child: const Text('Rejeter'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: enTraitement ? null : () => _approuver(d),
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusOk),
                                        child: enTraitement
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(
                                                    strokeWidth: 2.2, color: Colors.white),
                                              )
                                            : const Text('Approuver'),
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
    );
  }
}
