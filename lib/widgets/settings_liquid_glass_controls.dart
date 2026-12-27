import 'optical_glass.dart';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'spring_press_feedback.dart';

// These are local state-indication springs, not replacement button physics.
// Response .3 s and damping ratio 1 follow the installed Apple design guidance.
final _selectionSpring = SpringDescription.withDampingRatio(
  mass: 1,
  stiffness: math.pow(2 * math.pi / .3, 2).toDouble(),
  ratio: 1,
);

bool _reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);

void _retarget(AnimationController position, double target, bool reduced) {
  if (reduced) {
    position.value = target;
  } else {
    position.animateWith(
      SpringSimulation(
        _selectionSpring,
        position.value,
        target,
        position.velocity,
        tolerance: const Tolerance(distance: .001, velocity: .001),
        snapToEnd: true,
      ),
    );
  }
}

/// A controlled, Settings-only selector with one continuously moving capsule.
///
/// No preference, callback deduplication, or haptic policy lives here. The owner
/// supplies its real setting and retains its existing accepted-change handler.
class SettingsGlassSegmentedControl extends StatefulWidget {
  const SettingsGlassSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    required this.keyPrefix,
    this.icons,
    this.palette,
    this.inputLayer,
    this.adaptToLargeText = false,
  }) : assert(labels.length > 1),
       assert(selectedIndex >= 0 && selectedIndex < labels.length),
       assert(icons == null || icons.length == labels.length);

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onSelected;
  final String keyPrefix;
  final List<IconData>? icons;
  final AppPalette? palette;

  /// Lets Settings rows keep all options readable at the user's text size.
  /// The native input layer always retains its original horizontal layout.
  final bool adaptToLargeText;

  /// An existing native segmented input can opt into the same moving material.
  /// It must lay out equally sized, transparent segments in the available width.
  /// It remains the sole input/semantic layer (used by the Settings theme picker).
  final Widget? inputLayer;

  @override
  State<SettingsGlassSegmentedControl> createState() =>
      _SettingsGlassSegmentedControlState();
}

class _SettingsGlassSegmentedControlState
    extends State<SettingsGlassSegmentedControl>
    with SingleTickerProviderStateMixin {
  static const _trackInset = 4.0;
  static const _optionPadding = EdgeInsets.symmetric(
    horizontal: 5,
    vertical: 9,
  );
  static const _minimumTarget = 48.0;

  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );
  final List<FocusNode> _focusNodes = [];
  bool _reduced = false;
  bool _keyboardSelection = false;

  @override
  void initState() {
    super.initState();
    _syncFocusNodes();
  }

  void _syncFocusNodes() {
    while (_focusNodes.length < widget.labels.length) {
      _focusNodes.add(FocusNode());
    }
    while (_focusNodes.length > widget.labels.length) {
      _focusNodes.removeLast().dispose();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = _reduceMotion(context);
    if (_reduced) _position.value = widget.selectedIndex.toDouble();
  }

  @override
  void didUpdateWidget(SettingsGlassSegmentedControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFocusNodes();
    if (widget.selectedIndex != oldWidget.selectedIndex ||
        widget.labels.length != oldWidget.labels.length) {
      _retarget(
        _position,
        widget.selectedIndex.toDouble(),
        _reduced || _keyboardSelection,
      );
    }
    _keyboardSelection = false;
  }

  KeyEventResult _key(
    BuildContext context,
    KeyEvent event,
    int index, {
    required bool vertical,
  }) {
    if (widget.onSelected == null || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final int destination;
    if (key ==
        (vertical
            ? LogicalKeyboardKey.arrowUp
            : LogicalKeyboardKey.arrowLeft)) {
      destination = (index + (!vertical && rtl ? 1 : -1)).clamp(
        0,
        widget.labels.length - 1,
      );
    } else if (key ==
        (vertical
            ? LogicalKeyboardKey.arrowDown
            : LogicalKeyboardKey.arrowRight)) {
      destination = (index + (!vertical && rtl ? -1 : 1)).clamp(
        0,
        widget.labels.length - 1,
      );
    } else if (key == LogicalKeyboardKey.home) {
      destination = 0;
    } else if (key == LogicalKeyboardKey.end) {
      destination = widget.labels.length - 1;
    } else {
      return KeyEventResult.ignored;
    }
    _focusNodes[destination].requestFocus();
    _keyboardSelection = true;
    widget.onSelected!(destination);
    return KeyEventResult.handled;
  }

  TextStyle? _labelStyle(BuildContext context) => Theme.of(context)
      .textTheme
      .labelLarge
      ?.copyWith(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.12);

  double? _verticalOptionHeight(BuildContext context, double maxWidth) {
    final innerWidth = maxWidth - 2 * _trackInset;
    final optionChrome =
        _optionPadding.horizontal + (widget.icons == null ? 0 : 23);
    final labelWidth = (innerWidth / widget.labels.length - optionChrome).clamp(
      0.0,
      double.infinity,
    );
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    try {
      final labelStyle = _labelStyle(context);
      bool fits(String label) {
        painter.text = TextSpan(text: label, style: labelStyle);
        painter.layout(maxWidth: labelWidth);
        return painter.computeLineMetrics().length <= 1;
      }

      if (innerWidth / widget.labels.length >= _minimumTarget &&
          widget.labels.every(fits)) {
        return null;
      }
      final verticalWidth = math.max(0.0, innerWidth - optionChrome);
      var height = _minimumTarget;
      for (final label in widget.labels) {
        painter.text = TextSpan(text: label, style: labelStyle);
        painter.layout(maxWidth: verticalWidth);
        height = math.max(
          height,
          painter.height.ceilToDouble() + _optionPadding.vertical,
        );
      }
      return height;
    } finally {
      painter.dispose();
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.adaptToLargeText && widget.inputLayer == null
      ? LayoutBuilder(
          builder: (context, constraints) => _track(
            context,
            verticalOptionHeight: _verticalOptionHeight(
              context,
              constraints.maxWidth,
            ),
          ),
        )
      : _track(context);

  Widget _track(BuildContext context, {double? verticalOptionHeight}) {
    final palette = widget.palette ?? AppColors.palette;
    final enabled = widget.onSelected != null;
    final vertical = verticalOptionHeight != null;
    final duration = _reduced
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return TweenAnimationBuilder<_SegmentGlassMaterial>(
      tween: _SegmentGlassMaterialTween(
        end: _SegmentGlassMaterial.fromPalette(palette),
      ),
      duration: duration,
      builder: (context, material, _) => Container(
        key: ValueKey('${widget.keyPrefix}_track'),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: material.track,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: material.trackRim),
        ),
        child: Stack(
          children: [
            // The inner LayoutBuilder measures the final track, including the
            // tallest wrapped/localized label. Geometry is not tied to a phone's
            // width or to an assumed text height.
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = vertical
                          ? constraints.maxWidth
                          : constraints.maxWidth / widget.labels.length;
                      final height = vertical
                          ? constraints.maxHeight / widget.labels.length
                          : constraints.maxHeight;
                      return AnimatedBuilder(
                        animation: _position,
                        builder: (context, child) {
                          final index = _position.value.clamp(
                            0.0,
                            widget.labels.length - 1.0,
                          );
                          final physicalIndex =
                              !vertical &&
                                  Directionality.of(context) ==
                                      TextDirection.rtl
                              ? widget.labels.length - 1 - index
                              : index;
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Transform.translate(
                              offset: vertical
                                  ? Offset(0, physicalIndex * height)
                                  : Offset(physicalIndex * width, 0),
                              child: SizedBox(
                                key: ValueKey('${widget.keyPrefix}_capsule'),
                                width: width,
                                height: height,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: OpticalGlass(
                          lens: Lens.segment,
                          radius: BorderRadius.circular(12),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  material.capsuleTop,
                                  material.capsuleBottom,
                                ],
                              ),
                              border: Border.all(
                                color: material.capsuleRim,
                                width: .8,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: material.shadow,
                                  blurRadius: 7,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            widget.inputLayer ??
                _layoutOptions(verticalOptionHeight, [
                  for (var index = 0; index < widget.labels.length; index++)
                    Semantics(
                      key: ValueKey('${widget.keyPrefix}_$index'),
                      button: true,
                      enabled: enabled,
                      selected: index == widget.selectedIndex,
                      inMutuallyExclusiveGroup: true,
                      child: SpringPressFeedback.builder(
                        enabled: enabled,
                        builder: (context, states) => Focus(
                          canRequestFocus: false,
                          onKeyEvent: (_, event) =>
                              _key(context, event, index, vertical: vertical),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              focusNode: _focusNodes[index],
                              statesController: states,
                              splashFactory: NoSplash.splashFactory,
                              splashColor: Colors.transparent,
                              highlightColor: Colors.transparent,
                              overlayColor:
                                  WidgetStateProperty.resolveWith<Color?>(
                                    (states) =>
                                        states.contains(WidgetState.pressed)
                                        ? Colors.transparent
                                        : null,
                                  ),
                              borderRadius: BorderRadius.circular(12),
                              onTap: enabled
                                  ? () => widget.onSelected!(index)
                                  : null,
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: _minimumTarget,
                                ),
                                child: Padding(
                                  padding: _optionPadding,
                                  child: Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (widget.icons != null) ...[
                                          Icon(
                                            widget.icons![index],
                                            size: 18,
                                            color: palette.primaryText,
                                          ),
                                          const SizedBox(width: 5),
                                        ],
                                        Flexible(
                                          child: Text(
                                            widget.labels[index],
                                            textAlign: TextAlign.center,
                                            style: _labelStyle(context)
                                                ?.copyWith(
                                                  color: material
                                                      .foreground(
                                                        palette,
                                                        selected:
                                                            index ==
                                                            widget
                                                                .selectedIndex,
                                                      )
                                                      .withValues(
                                                        alpha: enabled
                                                            ? 1
                                                            : .45,
                                                      ),
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
          ],
        ),
      ),
    );
  }

  Widget _layoutOptions(double? verticalOptionHeight, List<Widget> options) {
    if (verticalOptionHeight != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final option in options)
            SizedBox(height: verticalOptionHeight, child: option),
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final option in options) Expanded(child: option)],
      ),
    );
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    _position.dispose();
    super.dispose();
  }
}

/// One authoritative material tween keeps label contrast tied to the colors
/// actually being painted, including when a theme interrupts that tween.
@immutable
class _SegmentGlassMaterial {
  const _SegmentGlassMaterial({
    required this.track,
    required this.trackRim,
    required this.capsuleTop,
    required this.capsuleBottom,
    required this.capsuleRim,
    required this.shadow,
  });

  factory _SegmentGlassMaterial.fromPalette(AppPalette palette) {
    final dark = palette.brightness == Brightness.dark;
    return _SegmentGlassMaterial(
      track: palette.background.withValues(alpha: dark ? .74 : .73),
      trackRim: palette.primaryText.withValues(alpha: dark ? .18 : .10),
      capsuleTop: Color.alphaBlend(
        Colors.white.withValues(alpha: dark ? .07 : .34),
        palette.surface.withValues(alpha: .82),
      ),
      capsuleBottom: palette.surface.withValues(alpha: .76),
      capsuleRim: Color.alphaBlend(
        Colors.white.withValues(alpha: dark ? .15 : .40),
        palette.primaryAccent.withValues(alpha: .18),
      ),
      shadow: palette.shadow.withValues(alpha: .10),
    );
  }

  final Color track;
  final Color trackRim;
  final Color capsuleTop;
  final Color capsuleBottom;
  final Color capsuleRim;
  final Color shadow;

  Color foreground(AppPalette palette, {required bool selected}) {
    final preferred = selected ? palette.primaryAccent : palette.primaryText;
    if (this == _SegmentGlassMaterial.fromPalette(palette)) return preferred;
    final trackFill = Color.alphaBlend(track, palette.surface);
    final backgrounds = [
      trackFill,
      Color.alphaBlend(capsuleTop, trackFill),
      Color.alphaBlend(capsuleBottom, trackFill),
    ];
    double minimumContrast(Color foreground) => backgrounds
        .map((background) {
          final a = foreground.computeLuminance();
          final b = background.computeLuminance();
          return (math.max(a, b) + .05) / (math.min(a, b) + .05);
        })
        .reduce(math.min);

    final alternate = selected ? palette.primaryText : palette.primaryAccent;
    // Preserve authored endpoint roles wherever they remain readable. During
    // a light/dark material blend, gold/cream can wash out against live gray.
    for (final candidate in [preferred, alternate]) {
      if (minimumContrast(candidate) >= 4.5) return candidate;
    }
    final blackContrast = minimumContrast(Colors.black);
    final whiteContrast = minimumContrast(Colors.white);
    // Across unlike overlapping fills no uniform color can always reach 4.5
    // simultaneously. Prefer the greater worst-case contrast without a glow,
    // outline, duplicate label, extra opaque backing or geometry change.
    return blackContrast >= whiteContrast ? Colors.black : Colors.white;
  }

  static _SegmentGlassMaterial lerp(
    _SegmentGlassMaterial a,
    _SegmentGlassMaterial b,
    double t,
  ) => _SegmentGlassMaterial(
    track: Color.lerp(a.track, b.track, t)!,
    trackRim: Color.lerp(a.trackRim, b.trackRim, t)!,
    capsuleTop: Color.lerp(a.capsuleTop, b.capsuleTop, t)!,
    capsuleBottom: Color.lerp(a.capsuleBottom, b.capsuleBottom, t)!,
    capsuleRim: Color.lerp(a.capsuleRim, b.capsuleRim, t)!,
    shadow: Color.lerp(a.shadow, b.shadow, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is _SegmentGlassMaterial &&
      other.track == track &&
      other.trackRim == trackRim &&
      other.capsuleTop == capsuleTop &&
      other.capsuleBottom == capsuleBottom &&
      other.capsuleRim == capsuleRim &&
      other.shadow == shadow;

  @override
  int get hashCode => Object.hash(
    track,
    trackRim,
    capsuleTop,
    capsuleBottom,
    capsuleRim,
    shadow,
  );
}

class _SegmentGlassMaterialTween extends Tween<_SegmentGlassMaterial> {
  _SegmentGlassMaterialTween({required _SegmentGlassMaterial super.end});

  @override
  _SegmentGlassMaterial lerp(double t) =>
      _SegmentGlassMaterial.lerp(begin ?? end!, end!, t);
}

/// Settings-only glass paint over a native [Switch]'s input and semantics.
///
/// The real Switch owns taps, drag recognition, keyboard activation, focus and
/// its checked/enabled semantic flags. Its local paint is transparent; the
/// excluded, non-interactive visual layer below is the only visible switch.
/// A callback never commits a visual value: only the owner's [value] does that.
class SettingsLiquidGlassSwitch extends StatefulWidget {
  const SettingsLiquidGlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.switchKey,
    this.keyPrefix = 'settings_glass_switch',
    this.semanticLabel,
    this.palette,
    this.focusNode,
    this.gentleThumbMotion = false,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key? switchKey;
  final String keyPrefix;
  final String? semanticLabel;
  final AppPalette? palette;
  final FocusNode? focusNode;

  /// Uses a shallow, bounded press and state transition for the reading-font preference.
  final bool gentleThumbMotion;

  @override
  State<SettingsLiquidGlassSwitch> createState() =>
      _SettingsLiquidGlassSwitchState();
}

class _SettingsLiquidGlassSwitchState extends State<SettingsLiquidGlassSwitch>
    with TickerProviderStateMixin {
  static const _pressDuration = Duration(milliseconds: 120);
  static const _releaseDuration = Duration(milliseconds: 180);
  static const _stateDuration = Duration(milliseconds: 160);
  static const _thumbEase = Cubic(.23, 1, .32, 1);

  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );
  int? _pointer;
  Offset? _origin;
  Offset? _dragOrigin;
  double _dragPosition = 0;
  bool _reduced = false;
  bool _focused = false;
  double _slop = kTouchSlop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = _reduceMotion(context);
    if (_reduced) {
      _position.value = widget.value ? 1 : 0;
      _press.value = 0;
    }
  }

  @override
  void didUpdateWidget(SettingsLiquidGlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _animateThumb(_position, widget.value ? 1 : 0, _stateDuration);
    }
    if (widget.onChanged == null && oldWidget.onChanged != null) _release();
  }

  void _animateThumb(
    AnimationController controller,
    double target,
    Duration duration,
  ) {
    if (_reduced || !widget.gentleThumbMotion) {
      _retarget(controller, target, _reduced);
      return;
    }
    controller.animateTo(target, duration: duration, curve: _thumbEase);
  }

  void _down(PointerDownEvent event) {
    if (widget.onChanged == null ||
        _pointer != null ||
        event.buttons != kPrimaryButton) {
      return;
    }
    _pointer = event.pointer;
    _origin = event.position;
    _slop = computeHitSlop(event.kind, MediaQuery.gestureSettingsOf(context));
    if (!_reduced) _animateThumb(_press, 1, _pressDuration);
  }

  void _move(PointerMoveEvent event) {
    if (_pointer != event.pointer || _origin == null) return;
    final delta = event.position - _origin!;
    if (_dragOrigin == null) {
      if (delta.dy.abs() > _slop && delta.dy.abs() > delta.dx.abs()) {
        _release();
        return;
      }
      if (delta.dx.abs() <= _slop || delta.dx.abs() <= delta.dy.abs()) return;
      _dragOrigin = event.position;
      _dragPosition = _position.value;
    }
    if (!_reduced) {
      final direction = Directionality.of(context) == TextDirection.rtl
          ? -1
          : 1;
      _position.value =
          (_dragPosition +
                  (event.position.dx - _dragOrigin!.dx) / 20 * direction)
              .clamp(0.0, 1.0);
    }
  }

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) _release();
  }

  void _release() {
    _pointer = null;
    _origin = null;
    _dragOrigin = null;
    _animateThumb(_press, 0, _releaseDuration);
    // This also returns a cancelled drag or a rejected/deferred save to the
    // owner's real value. A synchronous accepted change retargets next build.
    _animateThumb(_position, widget.value ? 1 : 0, _stateDuration);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette ?? AppColors.palette;
    final enabled = widget.onChanged != null;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _end,
      onPointerCancel: _end,
      child: SizedBox(
        width: 60,
        height: 48,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: TweenAnimationBuilder<_SwitchGlassColors>(
                      tween: _SwitchGlassColorsTween(
                        end: _SwitchGlassColors.fromPalette(palette),
                      ),
                      duration: _reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 160),
                      builder: (context, material, _) => AnimatedBuilder(
                        animation: Listenable.merge([_position, _press]),
                        builder: (context, child) {
                          final progress = _position.value.clamp(0.0, 1.0);
                          final press = _press.value.clamp(0.0, 1.0);
                          final scaleX =
                              1 +
                              (widget.gentleThumbMotion ? -.03 : .09) * press;
                          final scaleY =
                              1 -
                              (widget.gentleThumbMotion ? .03 : .035) * press;
                          final physical = rtl ? 1 - progress : progress;
                          final on = material.onTrack;
                          final track = Color.lerp(
                            material.offTrack,
                            on,
                            progress,
                          )!;
                          final thumb = Color.lerp(
                            material.offThumb,
                            Colors.white.withValues(alpha: .96),
                            progress,
                          )!;
                          return Opacity(
                            opacity: enabled ? 1 : .42,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: 4,
                                  top: 8,
                                  width: 52,
                                  height: 32,
                                  child: DecoratedBox(
                                    key: ValueKey('${widget.keyPrefix}_track'),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color.alphaBlend(
                                            Colors.white.withValues(
                                              alpha: .055,
                                            ),
                                            track,
                                          ),
                                          track,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Color.lerp(
                                          material.offRim,
                                          on.withValues(alpha: .50),
                                          progress,
                                        )!,
                                        width: .85,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 7,
                                  top: 11,
                                  child: Transform.translate(
                                    offset: Offset(20 * physical, 0),
                                    child: Transform.scale(
                                      scaleX: scaleX,
                                      scaleY: scaleY,
                                      child: SizedBox(
                                        key: ValueKey(
                                          '${widget.keyPrefix}_thumb',
                                        ),
                                        width: 26,
                                        height: 26,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              13,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                              colors: [
                                                Color.alphaBlend(
                                                  Colors.white.withValues(
                                                    alpha: .25,
                                                  ),
                                                  thumb,
                                                ),
                                                thumb,
                                              ],
                                            ),
                                            border: Border.all(
                                              color: material.thumbRim,
                                              width: .8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: material.shadow,
                                                blurRadius: 3,
                                                offset: const Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_focused &&
                                    FocusManager.instance.highlightMode ==
                                        FocusHighlightMode.traditional)
                                  Positioned(
                                    left: 1,
                                    top: 5,
                                    width: 58,
                                    height: 38,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(19),
                                        border: Border.all(
                                          color: material.onTrack,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: widget.semanticLabel,
                child: Opacity(
                  // Zero opacity omits ALL native paint, including the default
                  // thumb shadow. Hit testing and native semantics remain live.
                  opacity: 0,
                  alwaysIncludeSemantics: true,
                  child: Switch(
                    key: widget.switchKey,
                    value: widget.value,
                    onChanged: widget.onChanged,
                    focusNode: widget.focusNode,
                    onFocusChange: (focused) {
                      if (_focused != focused) {
                        setState(() => _focused = focused);
                      }
                    },
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    thumbColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    trackColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    trackOutlineColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    trackOutlineWidth: const WidgetStatePropertyAll(0),
                    overlayColor: const WidgetStatePropertyAll(
                      Colors.transparent,
                    ),
                    splashRadius: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _position.dispose();
    _press.dispose();
    super.dispose();
  }
}

@immutable
class _SwitchGlassColors {
  const _SwitchGlassColors({
    required this.offTrack,
    required this.onTrack,
    required this.offThumb,
    required this.offRim,
    required this.thumbRim,
    required this.shadow,
  });

  factory _SwitchGlassColors.fromPalette(AppPalette palette) {
    final dark = palette.brightness == Brightness.dark;
    return _SwitchGlassColors(
      offTrack: Color.alphaBlend(
        palette.primaryText.withValues(alpha: dark ? .10 : .08),
        palette.surface,
      ),
      onTrack: palette.primaryAccent,
      offThumb: Color.alphaBlend(
        Colors.white.withValues(alpha: dark ? .16 : .68),
        palette.surface,
      ),
      offRim: palette.primaryText.withValues(alpha: dark ? .25 : .18),
      thumbRim: Colors.white.withValues(alpha: dark ? .40 : .80),
      shadow: palette.shadow.withValues(alpha: .20),
    );
  }

  final Color offTrack;
  final Color onTrack;
  final Color offThumb;
  final Color offRim;
  final Color thumbRim;
  final Color shadow;

  static _SwitchGlassColors lerp(
    _SwitchGlassColors a,
    _SwitchGlassColors b,
    double t,
  ) => _SwitchGlassColors(
    offTrack: Color.lerp(a.offTrack, b.offTrack, t)!,
    onTrack: Color.lerp(a.onTrack, b.onTrack, t)!,
    offThumb: Color.lerp(a.offThumb, b.offThumb, t)!,
    offRim: Color.lerp(a.offRim, b.offRim, t)!,
    thumbRim: Color.lerp(a.thumbRim, b.thumbRim, t)!,
    shadow: Color.lerp(a.shadow, b.shadow, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is _SwitchGlassColors &&
      other.offTrack == offTrack &&
      other.onTrack == onTrack &&
      other.offThumb == offThumb &&
      other.offRim == offRim &&
      other.thumbRim == thumbRim &&
      other.shadow == shadow;

  @override
  int get hashCode =>
      Object.hash(offTrack, onTrack, offThumb, offRim, thumbRim, shadow);
}

class _SwitchGlassColorsTween extends Tween<_SwitchGlassColors> {
  _SwitchGlassColorsTween({required _SwitchGlassColors super.end});

  @override
  _SwitchGlassColors lerp(double t) =>
      _SwitchGlassColors.lerp(begin ?? end!, end!, t);
}
