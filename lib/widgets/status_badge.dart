import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reproduit le composant `.chip` des maquettes : fond clair (--success-l /
/// --secondary-l / --danger-l), texte foncé, pastille ronde, forme pilule.
class StatusBadge extends StatelessWidget {
  final Indicateur indicateur;
  final bool compact;
  final Color? backgroundOverride;
  final Color? foregroundOverride;

  const StatusBadge({
    super.key,
    required this.indicateur,
    this.compact = false,
    this.backgroundOverride,
    this.foregroundOverride,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: indicateur.color, shape: BoxShape.circle),
      );
    }
    final bg = backgroundOverride ?? indicateur.lightBackground;
    final fg = foregroundOverride ?? indicateur.textColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            indicateur.label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
