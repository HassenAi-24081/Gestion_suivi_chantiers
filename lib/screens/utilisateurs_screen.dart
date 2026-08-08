import 'package:flutter/material.dart';
import 'package:suivi_chantiers/models/utilisateur.dart';
import '../data/mock_data.dart';
import '../theme/app_theme.dart';
import 'auth/add_user.dart';

/// Écran "Utilisateurs" — annuaire de tous les membres de l'entreprise,
/// tous chantiers confondus. Auparavant seul un onglet "Équipe" existait
/// dans le détail d'un chantier (liste filtrée). Cet écran donne la vue
/// globale, avec recherche, pensée pour les rôles direction/conducteur.
class UtilisateursScreen extends StatefulWidget {
  const UtilisateursScreen({super.key});

  @override
  State<UtilisateursScreen> createState() => _UtilisateursScreenState();
}

class _UtilisateursScreenState extends State<UtilisateursScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  bool _chargement = true;
  String? _erreur;
  List<Utilisateur> _tous = [];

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
      final utilisateurs = await ApiService.fetchUtilisateurs();
      if (!mounted) return;
      setState(() {
        _tous = utilisateurs;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger les utilisateurs.';
        _chargement = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tous = _tous;
    final utilisateurs = _query.isEmpty
        ? tous
        : tous
            .where((u) =>
                u.nomComplet.toLowerCase().contains(_query.toLowerCase()) ||
                u.role.label.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Utilisateurs'),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.orange,
        tooltip: 'Ajouter un utilisateur',
        onPressed: () async {
          final cree = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const AddUserScreen()),
          );
          if (cree == true) _charger();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tous.length} membres · BTP Mauritanie SA',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un utilisateur…',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _chargement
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
                    : utilisateurs.isEmpty
                        ? const Center(child: Text('Aucun utilisateur trouvé.'))
                        : RefreshIndicator(
                            onRefresh: _charger,
                            child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: utilisateurs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final u = utilisateurs[i];
                      return Card(
                        child: ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          leading: CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.navy,
                            child: Text(
                              u.initiales,
                              style: const TextStyle(
                                  color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          title: Text(u.nomComplet,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          subtitle: Row(
                            children: [
                              Flexible(
                                child: Text(u.role.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5)),
                              ),
                              if (u.telephone.isNotEmpty) ...[
                                const Text(' · ', style: TextStyle(fontSize: 12.5)),
                                const Icon(Icons.phone_outlined,
                                    size: 12, color: AppColors.textSecondary),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(u.telephone,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 12.5, color: AppColors.textSecondary)),
                                ),
                              ],
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                size: 19, color: AppColors.textSecondary),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Modifier ${u.nomComplet} — à venir.')),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                          ),
          ),
        ],
      ),
    );
  }
}
