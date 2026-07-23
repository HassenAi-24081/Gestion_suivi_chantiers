import 'package:flutter/material.dart';
import '../logic/regles_metier.dart';
import '../models/chantier.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class ChantierCard extends StatelessWidget {
  final Chantier chantier;
  final VoidCallback onTap;

  const ChantierCard({super.key, required this.chantier, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final indicateur = ReglesMetier.indicateurSante(chantier);
    final avancement = ReglesMetier.avancementReelChantier(chantier.id);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      chantier.nom,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  StatusBadge(indicateur: indicateur, compact: true),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      chantier.adresse,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      chantier.statut.label,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: avancement / 100,
                  minHeight: 8,
                  backgroundColor: AppColors.divider,
                  valueColor: AlwaysStoppedAnimation(indicateur.color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Avancement : ${avancement.toStringAsFixed(0)}%',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  StatusBadge(indicateur: indicateur),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
