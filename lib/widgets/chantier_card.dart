import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/chantier.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

/// Reproduit `.chantier-card` de la maquette : nom + ville, chip de statut,
/// barre de progression colorée, ligne budget / date de fin.
///
/// L'indicateur de santé et l'avancement réel sont désormais calculés côté
/// serveur (ChantierService, §12.1-12.3) — voir ApiService.fetchIndicateurs
/// — et transmis par l'écran parent, qui les récupère une seule fois pour
/// toute la liste plutôt que de refaire un appel réseau par carte. Tant que
/// ces valeurs ne sont pas encore chargées, la carte affiche un état neutre.
class ChantierCard extends StatelessWidget {
  final Chantier chantier;
  final Indicateur? indicateur;
  final double? avancement;
  final VoidCallback onTap;

  const ChantierCard({
    super.key,
    required this.chantier,
    required this.onTap,
    this.indicateur,
    this.avancement,
  });

  @override
  Widget build(BuildContext context) {
    final indicateurAffiche = indicateur ?? Indicateur.ok;
    final avancementAffiche = avancement ?? 0;
    final chargement = indicateur == null;
    final fmt = NumberFormat.currency(locale: 'fr_FR', symbol: 'MRU', decimalDigits: 0);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chantier.nom,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 13, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                chantier.adresse,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  chargement
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : StatusBadge(indicateur: indicateurAffiche),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppColors.radiusPill),
                child: LinearProgressIndicator(
                  value: (avancementAffiche / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: AppColors.divider,
                  valueColor: AlwaysStoppedAnimation(indicateurAffiche.color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Budget ${fmt.format(chantier.budget)}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                  Text(
                    'Fin ${DateFormat('dd/MM/yyyy', 'fr_FR').format(chantier.dateFin)}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
