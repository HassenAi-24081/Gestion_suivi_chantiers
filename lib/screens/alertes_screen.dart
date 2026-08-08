import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/alerte.dart';
import '../theme/app_theme.dart';
import 'chantier_detail_screen.dart';

/// Écran "Alertes" — liste des alertes générées automatiquement (retard de
/// planning ou dépassement de budget, cf. règles §12.2/12.3). Le tableau de
/// bord affichait déjà un compteur d'alertes actives mais aucun écran ne
/// permettait de les consulter : c'est ce que cet écran ajoute.
class AlertesScreen extends StatefulWidget {
  const AlertesScreen({super.key});

  @override
  State<AlertesScreen> createState() => _AlertesScreenState();
}

class _AlertesScreenState extends State<AlertesScreen> {
  bool _chargement = true;
  String? _erreur;
  List<Alerte> _alertes = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final user = ApiService.utilisateurCourant;
    if (user == null) {
      setState(() {
        _chargement = false;
        _erreur = 'Non connecté.';
      });
      return;
    }
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final alertes = await ApiService.fetchAlertesUtilisateur(user.id);
      alertes.sort((a, b) => b.dateDeclenchement.compareTo(a.dateDeclenchement));
      if (!mounted) return;
      setState(() {
        _alertes = alertes;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger les alertes.';
        _chargement = false;
      });
    }
  }

  Future<void> _marquerLue(Alerte a) async {
    if (a.lue) return;
    // Mise à jour optimiste de l'UI, puis confirmation serveur.
    setState(() {
      final i = _alertes.indexWhere((x) => x.id == a.id);
      if (i != -1) {
        _alertes[i] = Alerte(
          id: a.id,
          chantierId: a.chantierId,
          chantierNom: a.chantierNom,
          utilisateurId: a.utilisateurId,
          type: a.type,
          seuil: a.seuil,
          message: a.message,
          dateDeclenchement: a.dateDeclenchement,
          lue: true,
        );
      }
    });
    try {
      await ApiService.marquerAlerteLue(a.id);
    } catch (_) {
      // Échec silencieux : l'alerte réapparaîtra comme non lue au prochain
      // chargement si la mise à jour serveur n'a pas abouti.
    }
  }

  Future<void> _toutMarquerLu() async {
    final aLire = _alertes.where((a) => !a.lue).toList();
    for (final a in aLire) {
      await _marquerLue(a);
    }
  }

  Color _typeColor(TypeAlerte type) {
    switch (type) {
      case TypeAlerte.retard:
        return AppColors.statusDanger;
      case TypeAlerte.budget:
        return AppColors.statusWarning;
    }
  }

  IconData _typeIcon(TypeAlerte type) {
    switch (type) {
      case TypeAlerte.retard:
        return Icons.schedule_rounded;
      case TypeAlerte.budget:
        return Icons.account_balance_wallet_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final alertes = _alertes;
    final fmt = DateFormat('d MMM yyyy · HH:mm', 'fr_FR');
    final nonLuesCount = alertes.where((a) => !a.lue).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes'),
        actions: [
          if (nonLuesCount > 0)
            TextButton(
              onPressed: _toutMarquerLu,
              child: const Text('Tout marquer comme lu',
                  style: TextStyle(color: Colors.white, fontSize: 12.5)),
            ),
        ],
      ),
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
              : alertes.isEmpty
                  ? const Center(child: Text('Aucune alerte pour le moment.'))
                  : RefreshIndicator(
                      onRefresh: _charger,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: alertes.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final a = alertes[i];
                          final estLue = a.lue;
                          final color = _typeColor(a.type);

                          return Card(
                            color: estLue
                                ? AppColors.surface
                                : color.withValues(alpha: 0.05),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                _marquerLue(a);
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ChantierDetailScreen(chantierId: a.chantierId),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(_typeIcon(a.type),
                                          color: color, size: 19),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  a.chantierNom,
                                                  style: TextStyle(
                                                    fontWeight: estLue
                                                        ? FontWeight.w600
                                                        : FontWeight.w800,
                                                    fontSize: 13.5,
                                                  ),
                                                ),
                                              ),
                                              if (!estLue)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  margin:
                                                      const EdgeInsets.only(left: 6),
                                                  decoration:const BoxDecoration(
                                                    color: AppColors.orange,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            a.message,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  a.type.label,
                                                  style: TextStyle(
                                                    color: color,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                fmt.format(a.dateDeclenchement),
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
