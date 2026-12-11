import 'package:flutter/material.dart';

import '../data/story_artwork_dimensions.dart';

/// Runtime crop in normalized page coordinates, preserving the panel's aspect
/// ratio. The original page asset stays shared with the comic reader.
class ComicPanelView extends StatelessWidget {
  final String asset;
  final Rect region;
  final String semanticLabel;
  const ComicPanelView({
    super.key,
    required this.asset,
    required this.region,
    required this.semanticLabel,
  });
  @override
  Widget build(BuildContext context) {
    final sourceRatio = storyArtworkAspectRatio(asset) ?? 2 / 3;
    return Semantics(
      label: semanticLabel,
      image: true,
      child: AspectRatio(
        aspectRatio: sourceRatio * region.width / region.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned(
                  left: -region.left * constraints.maxWidth / region.width,
                  top: -region.top * constraints.maxHeight / region.height,
                  width: constraints.maxWidth / region.width,
                  height: constraints.maxHeight / region.height,
                  child: Image.asset(
                    asset,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
