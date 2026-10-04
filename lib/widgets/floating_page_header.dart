import 'package:flutter/material.dart';
import 'glass.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

/// Balanced independent controls: no enclosing material behind the title.
class FloatingPageHeader extends StatelessWidget {
  const FloatingPageHeader({
    super.key,
    required this.title,
    this.titleStyle,
    this.showBack = true,
    this.onBack,
    this.trailing,
    this.backKey,
    this.titleKey,
    this.fitTitle = false,
  });
  final String title;
  final bool fitTitle;
  final TextStyle? titleStyle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Key? backKey, titleKey;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (showBack)
        RoundGlassBackButton(
          size: 50,
          clearMaterial: true,
          onTap: onBack,
          buttonKey: backKey,
        ),
      if (!showBack) const SizedBox(width: 50),
      const SizedBox(width: 10),
      Expanded(
        child: IgnorePointer(
          child: Semantics(
            header: true,
            child: fitTitle
                ? FittedBox(fit: BoxFit.scaleDown, child: _title(context))
                : _title(context),
          ),
        ),
      ),
      const SizedBox(width: 10),
      SizedBox(width: 50, height: 50, child: trailing),
    ],
  );
  Widget _title(BuildContext context) => Text(
    title,
    key: titleKey,
    textAlign: TextAlign.center,
    maxLines: fitTitle ? 1 : 2,
    overflow: TextOverflow.ellipsis,
    style:
        titleStyle ??
        AppFonts.display(
          Get.locale,
          base: TextStyle(
            fontSize: 28,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color:
                Theme.of(context).textTheme.titleLarge?.color ?? AppColors.ink,
            shadows: [
              Shadow(
                color: AppColors.cream.withValues(alpha: .7),
                blurRadius: 5,
              ),
            ],
          ),
        ),
  );
}

/// Content fills the viewport; only individual header controls own glass.
/// Scroll views supply their own initial top inset so content can pass behind.
class FloatingPageOverlay extends StatelessWidget {
  const FloatingPageOverlay({
    super.key,
    required this.header,
    required this.child,
  });
  final Widget header, child;
  static double contentInset(BuildContext context) =>
      28 + (MediaQuery.textScalerOf(context).scale(28) * 2.2).clamp(50, 124);
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: FloatingHeaderReadabilityFade(),
      ),
      Positioned(top: 8, left: 18, right: 18, child: header),
    ],
  );
}

/// A viewport-fixed background wash with no surface, border or hit target.
/// Content still colors the lenses as it passes underneath the fading edge.
class FloatingHeaderReadabilityFade extends StatelessWidget {
  const FloatingHeaderReadabilityFade({super.key});

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final height = (MediaQuery.textScalerOf(context).scale(28) * 2.2 + 28)
        .clamp(90.0, 110.0);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  background.withValues(alpha: isDark ? .88 : .84),
                  background.withValues(alpha: isDark ? .92 : .88),
                  background.withValues(alpha: isDark ? .48 : .42),
                  background.withValues(alpha: 0),
                ],
                stops: const [0, .62, .82, 1],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
