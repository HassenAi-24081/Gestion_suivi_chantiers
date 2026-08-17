import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/alerte.dart';
import '../theme/app_theme.dart';
import '../widgets/screen_header.dart';
import 'chantier_detail_screen.dart';

/// Écran "Alertes" — liste des alertes générées automatiquement (retard de
/// planning ou dépassement de budget, cf. règles §12.2/12.3). Le tableau de
/// bord affichait déjà un compteur d'alertes actives mais aucun écran ne
/// permettait de les consulter : c'est ce que cet écran ajoute.
class AlertesScreen extends StatefulWidget {
  /// Affiche le bouton retour de [ScreenHeader]. À désactiver lorsque cet
  /// écran est utilisé comme onglet racine de la navigation basse (voir
  /// AccueilScreen) : il n'y a alors rien à "dépiler", contrairement au
  /// cas où l'écran est ouvert via `Navigator.push` (ex. depuis le
  /// tableau de bord).
  final bool showBack;

  const AlertesScreen({super.key, this.showBack = true});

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
        _erreur = AppLocalizations.of(context).notConnectedMessage;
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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadAlertsError;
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
        return AppColors.destructive;
      case TypeAlerte.budget:
        return AppColors.warning;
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
    final t = AppLocalizations.of(context);
    final alertes = _alertes;
    final langCode = Localizations.localeOf(context).languageCode;
    final fmt = DateFormat('d MMM yyyy · HH:mm',
        langCode == 'ar' ? 'ar' : (langCode == 'en' ? 'en_US' : 'fr_FR'));
    final nonLuesCount = alertes.where((a) => !a.lue).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: ScreenHeader(
        title: t.alertsTabLabel,
        subtitle: t.alertsNeedAttentionSubtitle('$nonLuesCount'),
        showBack: widget.showBack,
        action: nonLuesCount > 0
            ? TextButton(
                onPressed: _toutMarquerLu,
                child: Text(t.markAllReadButton, style: AppTheme.sans(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.brand)),
              )
            : null,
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
                : alertes.isEmpty
                    ? Center(child: Text(t.noAlertYet, style: AppTheme.sans(color: AppColors.mutedForeground)))
                    : RefreshIndicator(
                        onRefresh: _charger,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                          itemCount: alertes.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final a = alertes[i];
                            final estLue = a.lue;
                            final color = _typeColor(a.type);

                            return Container(
                              decoration: BoxDecoration(
                                color: estLue ? AppColors.card : color.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(AppRadius.xl),
                                border: Border.all(color: estLue ? AppColors.border : color.withValues(alpha: 0.3)),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(AppRadius.xl),
                                onTap: () {
                                  _marquerLue(a);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ChantierDetailScreen(chantierId: a.chantierId),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.md)),
                                        child: Icon(_typeIcon(a.type), color: color, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    a.chantierNom,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: AppTheme.sans(fontSize: 14, fontWeight: estLue ? FontWeight.w600 : FontWeight.w800),
                                                  ),
                                                ),
                                                if (!estLue)
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    margin: const EdgeInsets.only(left: 6),
                                                    decoration: BoxDecoration(color: AppColors.warning, shape: BoxShape.circle),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(a.message, style: AppTheme.sans(fontSize: 12.5, color: AppColors.mutedForeground)),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                                                  child: Text(
                                                    a.type.label,
                                                    style: AppTheme.sans(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(fmt.format(a.dateDeclenchement), style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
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
      ),
    );
  }
}
