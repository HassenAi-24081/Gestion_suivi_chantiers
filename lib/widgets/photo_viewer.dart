import 'package:flutter/material.dart';

/// Ouvre une visionneuse plein écran (fond noir, zoom au pincement) pour
/// l'image à [url] — réutilisée par la galerie photos du chantier
/// (GaleriePhotosScreen) et la section photos du détail de rapport
/// (RapportDetailScreen) pour éviter deux implémentations divergentes.
Future<void> showPhotoViewer(BuildContext context, String url) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, __, ___) => _PhotoViewerScreen(url: url),
    ),
  );
}

class _PhotoViewerScreen extends StatelessWidget {
  final String url;
  const _PhotoViewerScreen({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            },
            errorBuilder: (context, error, stack) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }
}
