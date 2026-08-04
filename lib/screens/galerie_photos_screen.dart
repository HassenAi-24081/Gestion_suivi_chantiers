import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/mock_data.dart';
import '../models/photo_chantier.dart';
import '../theme/app_theme.dart';

class GaleriePhotosScreen extends StatefulWidget {
  final String chantierId;
  final bool embedded;

  const GaleriePhotosScreen({super.key, required this.chantierId, this.embedded = false});

  @override
  State<GaleriePhotosScreen> createState() => _GaleriePhotosScreenState();
}

class _GaleriePhotosScreenState extends State<GaleriePhotosScreen> {
  String? _tacheFiltre;
  bool _modeComparaison = false;

  bool _chargement = true;
  String? _erreur;
  List<PhotoChantier> _photos = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final photos = await ApiService.fetchPhotosDuChantier(widget.chantierId);
      if (!mounted) return;
      setState(() {
        _photos = photos;
        _chargement = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e is ApiException ? e.message : 'Impossible de charger les photos.';
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final taches = photos.map((p) => p.tacheNom).where((t) => t.isNotEmpty).toSet().toList();
    final filtrees = _tacheFiltre == null ? photos : photos.where((p) => p.tacheNom == _tacheFiltre).toList();

    final Widget content;
    if (_chargement) {
      content = const Center(child: CircularProgressIndicator());
    } else if (_erreur != null) {
      content = Center(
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
      );
    } else {
      content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          //
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filtreChip('Toutes', _tacheFiltre == null, () => setState(() => _tacheFiltre = null)),
                      ...taches.map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: _filtreChip(t, _tacheFiltre == t, () => setState(() => _tacheFiltre = t)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  _modeComparaison ? Icons.compare_rounded : Icons.compare_arrows_outlined,
                  color: _modeComparaison ? AppColors.orange : AppColors.textSecondary,
                ),
                tooltip: 'Mode comparaison avant / après',
                onPressed: () => setState(() => _modeComparaison = !_modeComparaison),
              ),
            ],
          ),
        ),
        Expanded(
          child: _modeComparaison
              ? _buildComparaison(filtrees)
              : _buildGrille(filtrees),
        ),
      ],
      );
    }

    if (widget.embedded) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Galerie photos')),
      body: content,
    );
  }

  Widget _filtreChip(String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap());
  }

  Widget _buildGrille(List<PhotoChantier> photos) {
    if (photos.isEmpty) {
      return const Center(child: Text('Aucune photo pour ce filtre.'));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: photos.length,
      itemBuilder: (context, i) => _PhotoTile(photo: photos[i]),
    );
  }

  Widget _buildComparaison(List<PhotoChantier> photos) {
    if (photos.length < 2) {
      return const Center(child: Text('Pas assez de photos pour comparer.'));
    }
    final avant = photos.last;
    final apres = photos.first;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: _comparaisonCard('Avant', avant)),
          const SizedBox(width: 12),
          Expanded(child: _comparaisonCard('Après', apres)),
        ],
      ),
    );
  }

  Widget _comparaisonCard(String label, PhotoChantier photo) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(child: Icon(Icons.image_outlined, size: 40, color: AppColors.navy)),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          DateFormat('d MMM, HH:mm', 'fr_FR').format(photo.horodatage),
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final PhotoChantier photo;
  const _PhotoTile({required this.photo});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        color: AppColors.navy.withValues(alpha: 0.08),
        child: Stack(
          children: [
            const Center(child: Icon(Icons.image_outlined, color: AppColors.navy, size: 28)),
            if (photo.estAnnotee)
              const Positioned(
                top: 6,
                right: 6,
                child: Icon(Icons.edit_outlined, size: 14, color: AppColors.orange),
              ),
            Positioned(
              left: 6,
              bottom: 6,
              right: 6,
              child: Text(
                DateFormat('d MMM').format(photo.horodatage),
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
