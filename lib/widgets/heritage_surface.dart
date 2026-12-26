import 'package:flutter/material.dart';
import 'package:vector_graphics/vector_graphics.dart';
import '../theme/app_theme.dart';

enum HeritagePage { standard, home, settings }

/// The asset transformer compiles these editable SVGs to binary vectors.
/// Only the background owns the expanded canvas when the keyboard opens.
class HeritageSurface extends StatelessWidget {
  const HeritageSurface({
    super.key,
    this.palette,
    this.page = HeritagePage.standard,
    this.strength = 1,
    this.anchorViewport = false,
  });
  final AppPalette? palette;
  final HeritagePage page;
  final double strength;
  final bool anchorViewport;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final p = palette ?? AppColors.palette;
    final viewport = MediaQuery.sizeOf(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, box) {
              final height = anchorViewport && viewport.height > box.maxHeight
                  ? viewport.height
                  : box.maxHeight;
              final landscape = box.maxWidth > height;
              final ratio = landscape
                  ? height / box.maxWidth
                  : box.maxWidth / height;
              final prefix = page == HeritagePage.standard
                  ? ''
                  : '${page.name}-${ratio >= .59 ? "wide-" : ""}';
              return OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: height,
                maxHeight: height,
                child: RepaintBoundary(
                  child: ColoredBox(
                    color: p.background,
                    child: RotatedBox(
                      quarterTurns: landscape ? 1 : 0,
                      child: SizedBox.expand(
                        child: VectorGraphic(
                          loader: AssetBytesLoader(
                            'assets/heritage/$prefix${p.identity.name}.svg',
                          ),
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          colorFilter: strength == 1
                              ? null
                              : ColorFilter.mode(
                                  p.background.withValues(alpha: 1 - strength),
                                  BlendMode.srcOver,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
