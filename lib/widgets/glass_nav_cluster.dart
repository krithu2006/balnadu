import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// The floating bottom navigation cluster: a two-zone Home/Profile toggle
/// switch, plus Search as a separate circular button beside it.
///
/// The toggle is deliberately *not* three independent tab buttons. Home and
/// Profile are two halves of one control whose filled thumb slides between
/// them, so switching reads as flipping a switch rather than as swapping a
/// tab. Search stays outside that control because it is not part of the same
/// either/or choice.
///
/// Tab indices match the existing ones the screen already uses: 0 Home,
/// 1 Search, 2 Profile.
class GlassNavCluster extends StatelessWidget {
  /// Height of the cluster itself, and the gap between it and the screen
  /// bottom. The cluster overlays scroll content rather than reserving it.
  static const double height = 64;
  static const double gap = 12;

  /// Stronger than standard chrome because this bar deliberately reveals
  /// moving cards and lists beneath it.
  static const double frostedBlur = 28;

  /// Keeps the switch readable on tablets and desktops. Without this cap the
  /// Home/Profile thumb stretches into a long desktop rail.
  static const double maxWidth = 680;

  /// Space between the toggle pill and the standalone Search button.
  static const double _spacing = 12;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String homeLabel;
  final String searchLabel;
  final String profileLabel;

  const GlassNavCluster({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.homeLabel,
    required this.searchLabel,
    required this.profileLabel,
  });

  /// Chrome is over live, scrolling content, so it needs real blur plus a
  /// lighter tint than a resting card. The prior strong (68%) light fill
  /// obscured the backdrop and made this read as solid instead of frosted.
  static Color frostedFill(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppColors.creamCard.withValues(alpha: isDark ? .62 : .38);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, gap),
            child: SizedBox(
              height: height,
              child: Row(
                children: [
                  Expanded(
                    child: _HomeProfileToggle(
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onDestinationSelected,
                      homeLabel: homeLabel,
                      profileLabel: profileLabel,
                    ),
                  ),
                  const SizedBox(width: _spacing),
                  _SearchButton(
                    selected: selectedIndex == 1,
                    label: searchLabel,
                    onTap: () => onDestinationSelected(1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vertical space the floating nav cluster takes over the body. The Scaffold
/// sets `extendBody: true` so content passes behind the glass, so each tab
/// adds this to the bottom padding of its scroll view to keep the last item
/// reachable. Does not include the system inset — the tabs' own [SafeArea]
/// still handles that.
const double kGlassNavClusterInset =
    GlassNavCluster.height + GlassNavCluster.gap;

/// The end-of-list tail required to bring a final card completely above the
/// floating controls. Cards still pass under the glass while scrolling, but
/// no section can become permanently obscured at the end of a list.
const double kGlassNavContentUnderlapPadding = kGlassNavClusterInset + 24;

/// Identifies the sliding thumb so a test can assert where it actually is
/// mid-slide, which is the one part of this control that cannot be checked
/// by looking at the selected index alone.
const Key navToggleThumbKey = ValueKey('nav_toggle_thumb');

/// Inner padding of the toggle's track. The sliding thumb sits inside this,
/// which also gives the thumb's slight overshoot somewhere to go instead of
/// clipping against the pill's rounded edge.
const double _trackPadding = 5;

/// How long the thumb takes to cross. Long enough to read as a deliberate
/// slide, short enough not to hold up the tab change behind it.
const Duration _slideDuration = Duration(milliseconds: 300);

/// A gentle overshoot: the thumb runs a few percent past its stop and settles
/// back, which is what makes this feel like a switch being flipped rather
/// than a highlight being redrawn. Kept small on purpose — the overshoot has
/// to fit inside [_trackPadding], and a larger one reads as sloppy rather
/// than springy at this size.
const Curve _slideCurve = Cubic(0.25, 1.10, 0.35, 1.0);

/// Home and Profile as the two halves of one sliding switch.
///
/// Stateful only to remember which half the thumb was last parked on. While
/// Search is the active tab neither half is selected, so the thumb fades out
/// — but it has to fade out *in place* and be there again when the user comes
/// back, which means remembering the side across that trip.
class _HomeProfileToggle extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String homeLabel;
  final String profileLabel;

  const _HomeProfileToggle({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.homeLabel,
    required this.profileLabel,
  });

  @override
  State<_HomeProfileToggle> createState() => _HomeProfileToggleState();
}

class _HomeProfileToggleState extends State<_HomeProfileToggle> {
  /// True when the thumb belongs on the Profile (right) half.
  late bool _onProfileSide = widget.selectedIndex == 2;

  @override
  void didUpdateWidget(_HomeProfileToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Index 1 (Search) leaves this untouched, parking the thumb where it was.
    if (widget.selectedIndex == 0) _onProfileSide = false;
    if (widget.selectedIndex == 2) _onProfileSide = true;
  }

  @override
  Widget build(BuildContext context) {
    // Registering the brightness makes the toggle repaint when the theme
    // flips, the same way GlassSurface does — AppColors is a static read and
    // would not rebuild this on its own.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onHome = widget.selectedIndex == 0;
    final onProfile = widget.selectedIndex == 2;
    final discoverStyle = widget.selectedIndex == 1;
    // Faded out (but still positioned) while Search owns the selection.
    final thumbVisible = onHome || onProfile;

    return GlassSurface(
      blurSigma: GlassNavCluster.frostedBlur,
      borderRadius: const BorderRadius.all(Radius.circular(32)),
      fill: GlassNavCluster.frostedFill(context),
      border: discoverStyle
          ? Border.all(
              color: AppColors.goldDeep.withValues(alpha: isDark ? .38 : .24),
              width: 1.05,
            )
          : null,
      boxShadow: discoverStyle
          ? [
              BoxShadow(
                color: AppColors.goldDeep.withValues(alpha: isDark ? .02 : .08),
                blurRadius: isDark ? 6 : 19,
                spreadRadius: isDark ? 0 : .5,
                offset: const Offset(0, 5),
              ),
              ...AppColors.glassShadowLifted,
            ]
          : AppColors.glassShadowLifted,
      padding: const EdgeInsets.all(_trackPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return TweenAnimationBuilder<double>(
            // -1 parks the thumb on Home, +1 on Profile; the curve may carry
            // it a little past either before it settles.
            tween: Tween(end: _onProfileSide ? 1.0 : -1.0),
            duration: _slideDuration,
            curve: _slideCurve,
            builder: (context, t, _) {
              // Same 0..1 travel drives the label colours, so the text warms
              // up exactly in step with the thumb arriving under it.
              final profileStrength = ((t + 1) / 2).clamp(0.0, 1.0);
              final homeStrength = 1 - profileStrength;
              return Stack(
                children: [
                  Align(
                    alignment: Alignment(t, 0),
                    child: AnimatedOpacity(
                      opacity: thumbVisible ? 1 : 0,
                      duration: _slideDuration,
                      curve: Curves.easeOut,
                      child: _Thumb(
                        key: navToggleThumbKey,
                        width: halfWidth,
                        isDark: isDark,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _ToggleZone(
                          outlineIcon: Icons.home_outlined,
                          filledIcon: Icons.home_rounded,
                          label: widget.homeLabel,
                          strength: thumbVisible ? homeStrength : 0,
                          selected: onHome,
                          onTap: () => widget.onDestinationSelected(0),
                        ),
                      ),
                      Expanded(
                        child: _ToggleZone(
                          outlineIcon: Icons.person_outline_rounded,
                          filledIcon: Icons.person_rounded,
                          label: widget.profileLabel,
                          strength: thumbVisible ? profileStrength : 0,
                          selected: onProfile,
                          onTap: () => widget.onDestinationSelected(2),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// The sliding highlight. Built as its own small pane of lit glass — a
/// saffron gradient with a specular top rim and a soft glow beneath — rather
/// than a flat block, so it belongs to the same material as the pill it
/// travels inside.
class _Thumb extends StatelessWidget {
  final double width;
  final bool isDark;

  const _Thumb({super.key, required this.width, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(27),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.goldTint.withValues(alpha: isDark ? .40 : .62),
            AppColors.goldTintSoft.withValues(alpha: isDark ? .32 : .48),
          ],
        ),
        border: Border.all(
          color: AppColors.glassSpecular.withValues(alpha: isDark ? .16 : .60),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.saffronDeep.withValues(alpha: isDark ? .045 : .28),
            blurRadius: isDark ? 6 : 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }
}

/// One half of the toggle. [strength] is 0 when fully unselected and 1 when
/// the thumb has fully arrived, and drives the icon crossfade and label
/// colour so both track the slide rather than snapping at the tap.
class _ToggleZone extends StatelessWidget {
  final IconData outlineIcon;
  final IconData filledIcon;
  final String label;
  final double strength;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleZone({
    required this.outlineIcon,
    required this.filledIcon,
    required this.label,
    required this.strength,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = AppColors.maroon;
    final inactive = AppColors.inkSoft;
    final labelColor = Color.lerp(inactive, active, strength)!;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(27),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Both icons are painted and cross-faded rather than swapped,
              // so the outline does not pop to filled a frame before the
              // thumb gets there.
              Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 1 - strength,
                    child: Icon(outlineIcon, size: 22, color: inactive),
                  ),
                  Opacity(
                    opacity: strength,
                    child: Icon(filledIcon, size: 22, color: active),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              // Kannada's labels are long enough to overrun half a pill at
              // full size; scaling down beats truncating a nav label.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: labelColor,
                      fontSize: 11,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search, as its own circle of glass sitting apart from the toggle. It gets
/// the same saffron lit treatment as the thumb when it is the active tab, so
/// selection looks the same wherever it lands in the cluster.
class _SearchButton extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _SearchButton({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const radius = BorderRadius.all(Radius.circular(32));

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: GlassSurface(
          blurSigma: GlassNavCluster.frostedBlur,
          borderRadius: radius,
          fill: GlassNavCluster.frostedFill(context),
          border: selected
              ? Border.all(
                  color: AppColors.goldDeep.withValues(
                    alpha: isDark ? .82 : .62,
                  ),
                  width: 1.05,
                )
              : null,
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.goldDeep.withValues(
                      alpha: isDark ? .035 : .18,
                    ),
                    blurRadius: isDark ? 7 : 20,
                    spreadRadius: isDark ? 0 : 1,
                    offset: const Offset(0, 4),
                  ),
                  ...AppColors.glassShadowLifted,
                ]
              : AppColors.glassShadowLifted,
          child: SizedBox(
            width: GlassNavCluster.height,
            height: GlassNavCluster.height,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: AnimatedContainer(
                  duration: _slideDuration,
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: selected
                        ? LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.goldTint.withValues(
                                alpha: isDark ? .40 : .62,
                              ),
                              AppColors.goldTintSoft.withValues(
                                alpha: isDark ? .32 : .48,
                              ),
                            ],
                          )
                        : null,
                  ),
                  child: Icon(
                    selected ? Icons.search_rounded : Icons.search_outlined,
                    size: 24,
                    color: selected ? AppColors.maroon : AppColors.inkSoft,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
