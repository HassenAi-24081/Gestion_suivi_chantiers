import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/mock_data.dart';
import '../../models/entreprise.dart';
import '../../theme/app_theme.dart';

/// File d'attente de validation des entreprises — réservée au Super Admin.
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
  List<Entreprise> _entreprises = [];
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
      final entreprises = await ApiService.fetchEntreprisesEnAttente();
      if (!mounted) return;
      setState(() {
        _entreprises = entreprises;
        _chargement = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erreur = 'Impossible de charger les entreprises en attente.';
        _chargement = false;
      });
    }
  }

  String? get _superAdminId => ApiService.utilisateurCourant?.id;

  Future<void> _valider(Entreprise e) async {
    final superAdminId = _superAdminId;
    if (superAdminId == null) return;
    setState(() => _enTraitement.add(e.id));
    try {
      await ApiService.validerEntreprise(e.id, superAdminId);
      if (!mounted) return;
      setState(() => _entreprises.removeWhere((x) => x.id == e.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${e.nom} validée.'), backgroundColor: AppColors.statusOk),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.statusDanger),
      );
    } finally {
      if (mounted) setState(() => _enTraitement.remove(e.id));
    }
  }

  Future<void> _rejeter(Entreprise e) async {
    final superAdminId = _superAdminId;
    if (superAdminId == null) return;
    final motifController = TextEditingController();
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Rejeter ${e.nom}'),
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

    setState(() => _enTraitement.add(e.id));
    try {
      await ApiService.rejeterEntreprise(e.id, superAdminId, motif);
      if (!mounted) return;
      setState(() => _entreprises.removeWhere((x) => x.id == e.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${e.nom} rejetée.'), backgroundColor: AppColors.statusDanger),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.message), backgroundColor: AppColors.statusDanger),
      );
    } finally {
      if (mounted) setState(() => _enTraitement.remove(e.id));
    }
  }

  Future<void> _ouvrirDocument(Entreprise e) async {
    final uri = Uri.tryParse(e.documentJustificatifUrl);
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Entreprises à valider'),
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
              : _entreprises.isEmpty
                  ? const Center(
                      child: Text(
                        'Aucune entreprise en attente de validation.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _charger,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _entreprises.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final e = _entreprises[index];
                          final enTraitement = _enTraitement.contains(e.id);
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
                                  e.nom,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                ),
                                const SizedBox(height: 4),
                                if (e.email.isNotEmpty)
                                  Text(e.email, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                                if (e.telephone.isNotEmpty)
                                  Text(e.telephone, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                                const SizedBox(height: 8),
                                Text(
                                  'Soumis le ${DateFormat('d MMM yyyy à HH:mm', 'fr_FR').format(e.documentSoumisLe)}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap: () => _ouvrirDocument(e),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.description_outlined, size: 18, color: AppColors.navy),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          e.documentJustificatifNom.isEmpty
                                              ? 'Voir le document justificatif'
                                              : e.documentJustificatifNom,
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
                                        onPressed: enTraitement ? null : () => _rejeter(e),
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
                                        onPressed: enTraitement ? null : () => _valider(e),
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusOk),
                                        child: enTraitement
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child: CircularProgressIndicator(
                                                    strokeWidth: 2.2, color: Colors.white),
                                              )
                                            : const Text('Valider'),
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
