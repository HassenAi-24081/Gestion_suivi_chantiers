import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/mock_data.dart';
import '../models/permissions.dart';
import '../models/rapport_journalier.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';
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

  @override
  void initState() {
    super.initState();
    _rapport = widget.rapport;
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
    setState(() => _actionEnCours = true);
    try {
      final miseAJour = await ApiService.validerRapport(_rapport.id, statut);
      if (!mounted) return;
      setState(() => _rapport = miseAJour);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(statut == StatutValidationRapport.valide
              ? 'Rapport approuvé.'
              : 'Complément demandé au chef de chantier.'),
          backgroundColor: AppColors.statusOk,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.statusDanger),
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _rapport;
    return Scaffold(
      appBar: AppBar(
        title: Text(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(r.date)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _StatutChip(statut: r.statutValidation),
                const SizedBox(width: 8),
                if (r.signe)
                  const Chip(
                    avatar: Icon(Icons.verified_outlined, size: 16, color: AppColors.statusOk),
                    label: Text('Signé électroniquement'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (_estApprouve)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: _LectureSeuleBanner(),
              ),
            const SizedBox(height: 20),
            if (widget.nomAuteur != null) ...[
              _InfoTile(icon: Icons.person_outline, label: 'Auteur', value: widget.nomAuteur!),
              const SizedBox(height: 12),
            ],
            _InfoTile(icon: Icons.wb_sunny_outlined, label: 'Météo', value: r.meteo),
            const SizedBox(height: 12),
            _InfoTile(
              icon: Icons.groups_outlined,
              label: 'Effectif présent',
              value: '${r.effectif} ouvriers',
            ),
            const SizedBox(height: 20),
            const Text('Incidents', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(
              r.incidents.isNotEmpty ? r.incidents : 'Aucun incident signalé.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            const Text('Observations', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(
              r.observations.isNotEmpty ? r.observations : 'Aucune observation.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),
            if (_peutModifier)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _actionEnCours ? null : _ouvrirModification,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Modifier'),
                ),
              ),
            if (_peutValider && !_estApprouve) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _actionEnCours
                      ? null
                      : () => _changerStatut(StatutValidationRapport.valide),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Approuver ce rapport'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _actionEnCours
                      ? null
                      : () => _changerStatut(StatutValidationRapport.rejete),
                  icon: const Icon(Icons.reply_outlined),
                  label: const Text('Demander un complément'),
                ),
              ),
            ],
          ],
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
        color: AppColors.statusOk.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline, size: 18, color: AppColors.statusOk),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ce rapport a été approuvé : il est désormais en lecture seule.',
              style: TextStyle(fontSize: 12.5, color: AppColors.statusOk, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Text('$label : ', style: const TextStyle(color: AppColors.textSecondary)),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
      ],
    );
  }
}

class _StatutChip extends StatelessWidget {
  final StatutValidationRapport statut;
  const _StatutChip({required this.statut});

  @override
  Widget build(BuildContext context) {
    final color = switch (statut) {
      StatutValidationRapport.valide => AppColors.statusOk,
      StatutValidationRapport.rejete => AppColors.statusDanger,
      StatutValidationRapport.enAttenteValidation => AppColors.statusWarning,
      StatutValidationRapport.brouillon => AppColors.textSecondary,
    };
    return Chip(
      label: Text(statut.label),
      backgroundColor: color.withValues(alpha: 0.12),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w700),
      visualDensity: VisualDensity.compact,
      side: BorderSide.none,
    );
  }
}
