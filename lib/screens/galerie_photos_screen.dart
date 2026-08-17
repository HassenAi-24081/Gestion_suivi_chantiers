import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../models/photo_chantier.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_viewer.dart';

/// Galerie photos d'un chantier — filtrable par tâche. Les tuiles chargent
/// la vraie image depuis PhotoChantier.url (Supabase Storage, voir
/// StorageService) et retombent sur une icône de remplacement tant que ce
/// n'est pas chargé ou en cas d'erreur réseau ; un tap ouvre la photo en
/// plein écran (photo_viewer.dart).
class GaleriePhotosScreen extends StatefulWidget {
  final String chantierId;
  final bool embedded;

  const GaleriePhotosScreen({super.key, required this.chantierId, this.embedded = false});

  @override
  State<GaleriePhotosScreen> createState() => _GaleriePhotosScreenState();
}

class _GaleriePhotosScreenState extends State<GaleriePhotosScreen> {
  String? _tacheFiltre;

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
        _erreur = e is ApiException ? e.message : AppLocalizations.of(context).loadPhotosError;
        _chargement = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final photos = _photos;
    final taches = photos.map((p) => p.tacheNom).where((n) => n.isNotEmpty).toSet().toList();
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
              Text(_erreur!, textAlign: TextAlign.center, style: AppTheme.sans(color: AppColors.mutedForeground)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _charger, child: Text(t.retry)),
            ],
          ),
        ),
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (taches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filtreChip(t.filterAll, _tacheFiltre == null, () => setState(() => _tacheFiltre = null)),
                    ...taches.map(
                      (tache) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _filtreChip(tache, _tacheFiltre == tache, () => setState(() => _tacheFiltre = tache)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _buildGrille(context, filtrees)),
        ],
      );
    }

    if (widget.embedded) {
      return Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: content);
    }

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(title: Text(t.photoGalleryTitle)),
      body: Padding(padding: const EdgeInsets.all(16), child: content),
    );
  }

  Widget _filtreChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandMuted : AppColors.secondary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? AppColors.brand : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTheme.sans(fontSize: 12.5, fontWeight: FontWeight.w600, color: selected ? AppColors.brand : AppColors.foreground),
        ),
      ),
    );
  }

  Widget _buildGrille(BuildContext context, List<PhotoChantier> photos) {
    if (photos.isEmpty) {
      return Center(child: Text(AppLocalizations.of(context).noPhotoForFilter, style: AppTheme.sans(color: AppColors.mutedForeground)));
    }
    return GridView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: photos.length,
      itemBuilder: (context, i) => _PhotoTile(photo: photos[i]),
    );
  }
}

/// Image réseau d'une photo de chantier, avec indicateur de chargement et
/// repli sur une icône si l'URL est vide ou le chargement échoue (photo
/// prise hors ligne pas encore synchronisée, lien expiré, etc.) — mutualisé
/// entre la tuile de grille et la section photos du détail de rapport.
class _PhotoImage extends StatelessWidget {
  final String url;
  final double iconSize;
  const _PhotoImage({required this.url, this.iconSize = 28});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Center(child: Icon(LucideIcons.image, size: iconSize, color: AppColors.brand));
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Center(
          child: SizedBox(
            width: iconSize * 0.6,
            height: iconSize * 0.6,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brand,
              value: progress.expectedTotalBytes != null
                  ? (progress.cumulativeBytesLoaded / progress.expectedTotalBytes!)
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) =>
          Center(child: Icon(LucideIcons.image, size: iconSize, color: AppColors.brand)),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final PhotoChantier photo;
  const _PhotoTile({required this.photo});

  @override
  Widget build(BuildContext context) {
    final dateLocale = Localizations.localeOf(context).languageCode == 'ar'
        ? 'ar'
        : (Localizations.localeOf(context).languageCode == 'en' ? 'en_US' : 'fr_FR');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => showPhotoViewer(context, photo.url),
                    child: Container(
                      color: AppColors.brandMuted,
                      child: _PhotoImage(url: photo.url),
                    ),
                  ),
                ),
                if (photo.estAnnotee)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: Icon(LucideIcons.pencil, size: 12, color: AppColors.warning),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  photo.tacheNom.isEmpty ? DateFormat('d MMM', dateLocale).format(photo.horodatage) : photo.tacheNom,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.sans(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(DateFormat('d MMM', dateLocale).format(photo.horodatage), style: AppTheme.sans(fontSize: 11, color: AppColors.mutedForeground)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
