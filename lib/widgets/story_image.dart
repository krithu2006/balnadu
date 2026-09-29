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

  const StoryImage({
    super.key,
    required this.imagePath,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.cacheWidth,
    this.alignment = Alignment.center,
  });

  /// Resolves the right provider for a network URL or a bundled asset.
  static ImageProvider providerFor(String imagePath) =>
      imagePath.startsWith('http')
      ? NetworkImage(imagePath)
      : AssetImage(imagePath) as ImageProvider;

  @override
  Widget build(BuildContext context) {
    final isNetwork = imagePath.startsWith('http');

    final image = isNetwork
        ? Image.network(
            imagePath,
            fit: fit,
            alignment: alignment,
            cacheWidth: cacheWidth,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const _PlaceholderIllustration(loading: true);
            },
            errorBuilder: (context, error, stackTrace) =>
                const _PlaceholderIllustration(),
          )
        : Image.asset(
            imagePath,
            fit: fit,
            alignment: alignment,
            cacheWidth: cacheWidth,
            errorBuilder: (context, error, stackTrace) =>
                const _PlaceholderIllustration(),
          );

    final content = SizedBox.expand(child: image);

    if (borderRadius == null) return content;
    return ClipRRect(borderRadius: borderRadius!, child: content);
  }
}

class _PlaceholderIllustration extends StatelessWidget {
  final bool loading;

  const _PlaceholderIllustration({this.loading = false});

  @override
  Widget build(BuildContext context) {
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
