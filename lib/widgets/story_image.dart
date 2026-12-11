import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Renders a story/page illustration. Accepts a network URL (http/https) or
/// a local asset path, and falls back to a soft placeholder icon if the
/// image can't be loaded — useful until real illustrations are dropped in.
class StoryImage extends StatelessWidget {
  final String imagePath;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final int? cacheWidth;
  final Alignment alignment;
  final Key? imageKey;
  final bool cardArtwork;

  const StoryImage({
    super.key,
    required this.imagePath,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.alignment = Alignment.center,
    this.imageKey,
    this.cardArtwork = false,
  });

  /// Resolves the right provider for a network URL or a bundled asset.
  static ImageProvider providerFor(String imagePath) =>
      imagePath.startsWith('http')
      ? NetworkImage(imagePath)
      : AssetImage(imagePath) as ImageProvider;

  @override
  Widget build(BuildContext context) {
    final isNetwork = imagePath.startsWith('http');
    final fallback = _PlaceholderIllustration(cardArtwork: cardArtwork);

    final image = isNetwork
        ? Image.network(
            imagePath,
            key: imageKey,
            fit: fit,
            alignment: alignment,
            cacheWidth: cacheWidth,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const _PlaceholderIllustration(loading: true);
            },
            errorBuilder: (context, error, stackTrace) => fallback,
          )
        : Image.asset(
            imagePath,
            key: imageKey,
            fit: fit,
            alignment: alignment,
            cacheWidth: cacheWidth,
            errorBuilder: (context, error, stackTrace) => fallback,
          );

    // Let the surrounding card glass show around a contained illustration.
    // The viewport stays fixed for loading, decoded art and error states.
    final content = SizedBox.expand(child: image);

    if (borderRadius == null) return content;
    return ClipRRect(borderRadius: borderRadius!, child: content);
  }
}

class _PlaceholderIllustration extends StatelessWidget {
  final bool loading;

  final bool cardArtwork;

  const _PlaceholderIllustration({
    this.loading = false,
    this.cardArtwork = false,
  });

  @override
  Widget build(BuildContext context) {
    if (cardArtwork) {
      return Center(
        child: Icon(
          Icons.auto_stories_rounded,
          size: 30,
          color: AppColors.maroon,
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.saffron, AppColors.maroon],
        ),
      ),
      child: Center(
        child: loading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Icon(
                Icons.auto_stories_rounded,
                size: 64,
                color: Colors.white,
              ),
      ),
    );
  }
}
