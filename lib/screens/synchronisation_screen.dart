import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Écran "Synchronisation" — détail de l'état de synchro (réseau, dernière
/// synchro, éléments en attente) et historique des dernières actions.
/// N'existait pas : seul le bandeau compact SyncBanner était disponible.
class SynchronisationScreen extends StatefulWidget {
  const SynchronisationScreen({super.key});

  @override
  State<SynchronisationScreen> createState() => _SynchronisationScreenState();
}

class _SynchronisationScreenState extends State<SynchronisationScreen> {
  bool _synchronisation = false;

  // Historique factice — à remplacer par un vrai journal de synchro une fois
  // le backend Spring Boot / la file d'attente offline branchés.
  final _historique = const [
    ('Rapport journalier envoyé', '09:12'),
    ('3 photos téléversées', '09:11'),
    ('Dépense ajoutée', 'Hier, 17:40'),
    ('Rapport journalier envoyé', 'Hier, 16:05'),
  ];

  Future<void> _synchroniser() async {
    setState(() => _synchronisation = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _synchronisation = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Synchronisation terminée.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Synchronisation')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.statusOk.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: _synchronisation
                      ? const Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(
                              strokeWidth: 3, color: AppColors.statusOk),
                        )
                      : const Icon(Icons.sync_rounded, color: AppColors.statusOk, size: 38),
                ),
                const SizedBox(height: 16),
                Text(
                  _synchronisation ? 'Synchronisation en cours…' : 'Toutes les données sont à jour',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text("Dernière synchronisation : aujourd'hui à 09:12",
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                _infoRow(Icons.wifi_rounded, 'État réseau', 'Connecté (Wi-Fi)', AppColors.statusOk),
                const Divider(height: 1, indent: 56),
                _infoRow(Icons.history_rounded, 'Dernière synchro', "Aujourd'hui, 09:12", null),
                const Divider(height: 1, indent: 56),
                _infoRow(Icons.pending_actions_rounded, 'Données en attente', '0 élément', null),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.sync_rounded),
              label: const Text('Synchroniser maintenant'),
              onPressed: _synchronisation ? null : _synchroniser,
            ),
          ),
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text('Historique', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < _historique.length; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 16),
                  ListTile(
                    dense: true,
                    title: Text(_historique[i].$1, style: const TextStyle(fontSize: 13.5)),
                    trailing: Text(_historique[i].$2,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, Color? valueColor) {
    return ListTile(
      leading: Icon(icon, color: AppColors.navy, size: 20),
      title: Text(label, style: const TextStyle(fontSize: 13.5)),
      trailing: Text(
        value,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: valueColor ?? AppColors.textPrimary,
        ),
      ),
    );
  }
}
