import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import 'about_screen.dart';
import 'synchronisation_screen.dart';
import 'terms_screen.dart';

/// Écran "Paramètres" — préférences générales, données/synchronisation et
/// informations sur l'application. N'existait pas auparavant.
class ParametresScreen extends StatefulWidget {
  const ParametresScreen({super.key});

  @override
  State<ParametresScreen> createState() => _ParametresScreenState();
}

class _ParametresScreenState extends State<ParametresScreen> {
  bool _notifications = true;
  bool _syncAuto = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('Général'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: _iconBadge(Icons.language_rounded),
                  title: const Text('Langue'),
                  trailing: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Français', style: TextStyle(color: AppColors.textSecondary)),
                      Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                    ],
                  ),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Une seule langue disponible pour le moment.')),
                    );
                  },
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: _iconBadge(Icons.notifications_active_outlined),
                  title: const Text('Notifications'),
                  value: _notifications,
                  activeThumbColor: AppColors.navy,
                  onChanged: (v) => setState(() => _notifications = v),
                ),
                const Divider(height: 1, indent: 56),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeController.mode,
                  builder: (context, mode, _) {
                    return SwitchListTile(
                      secondary: _iconBadge(Icons.dark_mode_outlined),
                      title: const Text('Mode sombre'),
                      value: mode == ThemeMode.dark,
                      activeThumbColor: AppColors.navy,
                      onChanged: (v) => ThemeController.toggle(v),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle('Données'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: _iconBadge(Icons.sync_rounded),
                  title: const Text('Synchronisation automatique'),
                  subtitle: const Text('Wi-Fi et données mobiles', style: TextStyle(fontSize: 12)),
                  value: _syncAuto,
                  activeThumbColor: AppColors.navy,
                  onChanged: (v) => setState(() => _syncAuto = v),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: _iconBadge(Icons.cloud_sync_outlined),
                  title: const Text('État de synchronisation'),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SynchronisationScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _sectionTitle('À propos'),
          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text('Version de l\'application'),
                  trailing: Text('1.0.0', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: const Text('À propos de l\'application'),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: const Text("Conditions d'utilisation"),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TermsScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  Widget _iconBadge(IconData icon) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppColors.navy),
      );
}
