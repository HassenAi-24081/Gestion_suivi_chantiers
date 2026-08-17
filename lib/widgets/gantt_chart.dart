import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/tache.dart';
import '../models/utilisateur.dart';
import '../theme/app_theme.dart';

/// Vue Gantt tactile simplifiée : une ligne par tâche, largeur ajustable
/// via pin-to-zoom (InteractiveViewer), dépendances indiquées par une
/// flèche pointillée reliant fin -> début.
class GanttChart extends StatefulWidget {
  final List<Tache> taches;

  /// Utilisateurs déjà chargés par l'écran parent, indexés par id — évite
  /// un appel réseau par tâche pour résoudre le nom du responsable dans
  /// l'infobulle.
  final Map<String, Utilisateur> utilisateursParId;

  const GanttChart(
      {super.key, required this.taches, this.utilisateursParId = const {}});

  @override
  State<GanttChart> createState() => _GanttChartState();
}

class _GanttChartState extends State<GanttChart> {
  double _dayWidth = 10;

  /// Pendant le geste de pincement, on laisse `InteractiveViewer` gérer le
  /// zoom nativement via sa propre matrice de transformation (fluide,
  /// ancrée sur le point focal). On ne touche PAS à `_dayWidth` pendant le
  /// geste : le faire (comme c'était le cas auparavant, dans
  /// `onInteractionUpdate`) reconstruit l'enfant avec une nouvelle largeur
  /// à chaque frame, ce qui invalide la géométrie sur laquelle
  /// `InteractiveViewer` calcule son point focal — les deux mécanismes de
  /// zoom se disputent alors le geste, ce qui donnait l'effet de zoom
  /// « bloqué »/saccadé. On attend la fin du geste (`onInteractionEnd`)
  /// pour figer l'échelle atteinte dans `_dayWidth`, puis on réinitialise
  /// la matrice de `InteractiveViewer` à l'identité — le contenu est alors
  /// reconstruit une seule fois, net, à la nouvelle largeur de colonne.
  final TransformationController _transformController = TransformationController();

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _terminerZoom(ScaleEndDetails details) {
    final echelle = _transformController.value.getMaxScaleOnAxis();
    if ((echelle - 1.0).abs() < 0.01) return; // pur geste de défilement, pas de zoom
    setState(() {
      _dayWidth = (_dayWidth * echelle).clamp(4, 40);
    });
    _transformController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.taches.isEmpty) {
      return const Center(child: Text('Aucune tâche planifiée.'));
    }

    final start = widget.taches
        .map((t) => t.dateDebut)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final end = widget.taches
        .map((t) => t.dateFin)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final totalDays = end.difference(start).inDays + 1;
    final rowHeight = 52.0;
    final labelWidth = 140.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              Icon(Icons.pinch_outlined,
                  size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text('Pincez pour zoomer',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Expanded(
          child: InteractiveViewer(
            transformationController: _transformController,
            constrained: false,
            minScale: 0.5,
            maxScale: 4,
            onInteractionEnd: _terminerZoom,
            child: SizedBox(
              width: labelWidth + totalDays * _dayWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final t in widget.taches)
                    SizedBox(
                      height: rowHeight,
                      child: Row(
                        children: [
                          SizedBox(
                            width: labelWidth,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              child: Text(
                                t.titre,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _GridPainter(
                                        dayWidth: _dayWidth,
                                        totalDays: totalDays),
                                  ),
                                ),
                                Positioned(
                                  left: t.dateDebut.difference(start).inDays *
                                      _dayWidth,
                                  top: 12,
                                  width: (t.dateFin
                                              .difference(t.dateDebut)
                                              .inDays +
                                          1) *
                                      _dayWidth,
                                  height: 28,
                                  child: _TacheBar(
                                      tache: t,
                                      utilisateursParId:
                                          widget.utilisateursParId),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TacheBar extends StatelessWidget {
  final Tache tache;
  final Map<String, Utilisateur> utilisateursParId;
  const _TacheBar({required this.tache, this.utilisateursParId = const {}});

  @override
  Widget build(BuildContext context) {
    final done = tache.avancement >= 100;
    final color = done ? AppColors.statusOk : AppColors.orange;
    final responsable =
        utilisateursParId[tache.responsableId]?.nomComplet ?? 'Non assigné';
    return Tooltip(
      message:
          '${tache.titre}\n${DateFormat('d MMM', 'fr_FR').format(tache.dateDebut)} → ${DateFormat('d MMM', 'fr_FR').format(tache.dateFin)}\n${tache.avancement.toStringAsFixed(0)}% — $responsable',
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color),
        ),
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: (tache.avancement / 100).clamp(0, 1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final double dayWidth;
  final int totalDays;

  _GridPainter({required this.dayWidth, required this.totalDays});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    // Une ligne verticale toutes les 7 jours (repère semaine).
    for (int d = 0; d <= totalDays; d += 7) {
      final x = d * dayWidth;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.dayWidth != dayWidth || oldDelegate.totalDays != totalDays;
}
