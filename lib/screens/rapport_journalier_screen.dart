import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/sync_banner.dart';

/// Formulaire guidé en étapes — objectif annoncé dans le concept :
/// saisie complète en moins de 5 minutes, sauvegarde locale automatique,
/// signature électronique, fonctionnement 100% hors ligne.
class RapportJournalierScreen extends StatefulWidget {
  final String chantierId;
  const RapportJournalierScreen({super.key, required this.chantierId});

  @override
  State<RapportJournalierScreen> createState() => _RapportJournalierScreenState();
}

class _RapportJournalierScreenState extends State<RapportJournalierScreen> {
  int _step = 0;
  String _meteo = 'Ensoleillé';
  double _effectif = 20;
  final _incidentsController = TextEditingController();
  bool _signe = false;
  final List<Offset> _signaturePoints = [];

  static const _meteoOptions = ['Ensoleillé', 'Nuageux', 'Pluie', 'Vent de sable'];

  @override
  void dispose() {
    _incidentsController.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 3) {
      setState(() => _step++);
    } else {
      _envoyer();
    }
  }

  void _envoyer() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Rapport enregistré localement. Il sera synchronisé automatiquement au retour du réseau.'),
        backgroundColor: AppColors.navy,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rapport journalier')),
      body: Column(
        children: [
          const SyncBanner(status: SyncStatus.offline),
          LinearProgressIndicator(
            value: (_step + 1) / 4,
            backgroundColor: AppColors.divider,
            valueColor: const AlwaysStoppedAnimation(AppColors.orange),
            minHeight: 4,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: _buildStep(),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Précédent'),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: (_step == 3 && !_signe) ? null : _next,
                      child: Text(_step < 3 ? 'Continuer' : 'Valider et signer'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _StepWrapper(
          title: 'Météo & effectif',
          subtitle: 'Étape 1 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Conditions météo', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: _meteoOptions.map((m) {
                  return ChoiceChip(
                    label: Text(m),
                    selected: _meteo == m,
                    onSelected: (_) => setState(() => _meteo = m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              const Text('Effectif présent sur le chantier', style: TextStyle(fontWeight: FontWeight.w600)),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _effectif,
                      min: 0,
                      max: 60,
                      divisions: 60,
                      activeColor: AppColors.orange,
                      label: _effectif.toInt().toString(),
                      onChanged: (v) => setState(() => _effectif = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _effectif.toInt().toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      case 1:
        return _StepWrapper(
          title: 'Incidents',
          subtitle: 'Étape 2 / 4',
          child: TextField(
            controller: _incidentsController,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'Décrire tout incident, arrêt de travail ou remarque particulière (facultatif)…',
            ),
          ),
        );
      case 2:
        return _StepWrapper(
          title: 'Photos d\'avancement',
          subtitle: 'Étape 3 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Les photos prises seront géolocalisées et horodatées automatiquement.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                children: [
                  ...List.generate(2, (i) => _photoThumb()),
                  DottedAddTile(onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ouvre l\'appareil photo (branché plus tard).')),
                    );
                  }),
                ],
              ),
            ],
          ),
        );
      case 3:
      default:
        return _StepWrapper(
          title: 'Signature électronique',
          subtitle: 'Étape 4 / 4',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Signez pour valider le rapport du jour.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppColors.radiusMd),
                  border: Border.all(color: AppColors.divider),
                ),
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _signaturePoints.add(details.localPosition);
                      _signe = true;
                    });
                  },
                  onPanEnd: (_) => setState(() => _signaturePoints.add(Offset.infinite)),
                  child: CustomPaint(
                    painter: _SignaturePainter(points: _signaturePoints),
                    child: Container(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _signe ? 'Signature enregistrée' : 'Tracez votre signature ci-dessus',
                    style: TextStyle(
                      fontSize: 12,
                      color: _signe ? AppColors.statusOk : AppColors.textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _signaturePoints.clear();
                      _signe = false;
                    }),
                    child: const Text('Effacer'),
                  ),
                ],
              ),
            ],
          ),
        );
    }
  }

  Widget _photoThumb() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.navy.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.image_outlined, color: AppColors.navy),
    );
  }
}

class DottedAddTile extends StatelessWidget {
  final VoidCallback onTap;
  const DottedAddTile({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.orange, style: BorderStyle.solid),
        ),
        child: const Icon(Icons.add_a_photo_outlined, color: AppColors.orange),
      ),
    );
  }
}

class _StepWrapper extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _StepWrapper({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(subtitle, style: const TextStyle(color: AppColors.orange, fontWeight: FontWeight.w600, fontSize: 12)),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<Offset> points;
  _SignaturePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != Offset.infinite && points[i + 1] != Offset.infinite) {
        canvas.drawLine(points[i], points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
