import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reproduit le composant `.chip` des maquettes : fond clair (--success-l /
/// --secondary-l / --danger-l), texte foncé, pastille ronde, forme pilule.
class StatusBadge extends StatelessWidget {
  final Indicateur indicateur;
  final bool compact;

  const StatusBadge({super.key, required this.indicateur, this.compact = false});

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: indicateur.color, shape: BoxShape.circle),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: indicateur.lightBackground,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: indicateur.textColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            indicateur.label,
            style: TextStyle(
              color: indicateur.textColor,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
