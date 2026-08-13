import 'package:flutter/material.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../models/entreprise.dart';
import '../models/tache.dart';
import '../models/utilisateur_detail.dart';
import '../theme/app_theme.dart';

/// Écran "Fiche utilisateur" — ouvert depuis la page Utilisateurs (Admin
/// Entreprise) en tapant sur un membre de l'équipe. Affiche nom complet,
/// email, téléphone, tâches assignées, chantiers assignés et les
/// informations de base de l'entreprise, via `GET /api/utilisateurs/{id}`
/// (le backend n'autorise cette lecture qu'à l'Admin Entreprise de la même
/// entreprise que la cible, ou au Super Admin — voir
/// UtilisateurService#verifierAccesLecture côté serveur).
class UserDetailScreen extends StatefulWidget {
  final String utilisateurId;

  const UserDetailScreen({super.key, required this.utilisateurId});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  bool _chargement = true;
  String? _erreur;
  UtilisateurDetail? _detail;
  Entreprise? _entreprise;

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
      final detail = await ApiService.fetchUtilisateurDetailById(widget.utilisateurId);

      Entreprise? entreprise;
      if (detail.utilisateur.entrepriseId != null) {
        try {
          entreprise = await ApiService.fetchEntrepriseById(detail.utilisateur.entrepriseId!);
        } catch (_) {
          // Informations d'entreprise facultatives pour cet écran ; on
          // n'empêche pas l'affichage du reste de la fiche si elles ne
          // peuvent pas être récupérées.
        }
      }

      if (!mounted) return;
      setState(() {
        _detail = detail;
        _entreprise = entreprise;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger la fiche utilisateur.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_detail?.utilisateur.nomComplet ?? 'Fiche utilisateur')),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_erreur!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _charger, child: const Text('Réessayer')),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _charger,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Center(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 40,
                              backgroundColor: AppColors.navy,
                              child: Text(
                                _detail!.utilisateur.initiales,
                                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(_detail!.utilisateur.nomComplet,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.orangeLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _detail!.utilisateur.role.label,
                                style: const TextStyle(
                                    color: AppColors.orange, fontWeight: FontWeight.w600, fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _infoTile(Icons.mail_outline, 'E-mail',
                                  _detail!.utilisateur.email.isEmpty ? '—' : _detail!.utilisateur.email),
                              const Divider(height: 1, indent: 56),
                              _infoTile(Icons.phone_outlined, 'Téléphone',
                                  _detail!.utilisateur.telephone.isEmpty ? '—' : _detail!.utilisateur.telephone),
                              const Divider(height: 1, indent: 56),
                              _infoTile(
                                Icons.circle,
                                'Statut du compte',
                                _detail!.utilisateur.actif ? 'Actif' : 'Désactivé',
                              ),
                              if (_entreprise != null) ...[
                                const Divider(height: 1, indent: 56),
                                _infoTile(Icons.business_outlined, 'Entreprise', _entreprise!.nom),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('Chantiers assignés (${_detail!.chantiersAssignes.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      if (_detail!.chantiersAssignes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('Aucun chantier assigné.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                        )
                      else
                        ..._detail!.chantiersAssignes.map(
                          (c) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: c.statut.chipBackground,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.apartment_outlined, size: 18, color: c.statut.chipColor),
                              ),
                              title: Text(c.nom, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text(c.statut.label, style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text('Tâches assignées (${_detail!.tachesAssignees.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                      if (_detail!.tachesAssignees.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('Aucune tâche assignée.',
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                        )
                      else
                        ..._detail!.tachesAssignees.map(
                          (t) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: _tacheStatutBackground(t.statut),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.checklist_rounded, size: 18, color: _tacheStatutColor(t.statut)),
                              ),
                              title: Text(t.titre, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              subtitle: Text('${t.statut.label} · ${t.chantierNom}',
                                  style: const TextStyle(fontSize: 12)),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: AppColors.navy),
      title: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }

  Color _tacheStatutColor(TacheStatut statut) {
    switch (statut) {
      case TacheStatut.aFaire:
        return AppColors.textSecondary;
      case TacheStatut.enCours:
        return AppColors.statusWarning;
      case TacheStatut.terminee:
        return AppColors.statusOk;
    }
  }

  Color _tacheStatutBackground(TacheStatut statut) {
    switch (statut) {
      case TacheStatut.aFaire:
        return AppColors.surface;
      case TacheStatut.enCours:
        return AppColors.statusWarningLight;
      case TacheStatut.terminee:
        return AppColors.statusOkLight;
    }
  }
}
