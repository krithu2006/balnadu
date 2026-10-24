import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'lab_spring.dart';

/// A small bounded glass pane. Blur is constant and clipped; never animated.
/// Uses inherited theme roles, including Balnadu's authored accent foregrounds.
class LabGlass extends StatelessWidget {
  const LabGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.light = 0,
    this.blur = 0,
    this.accent = false,
  });
  final Widget child;
  final double radius, light, blur;
  final bool accent;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    final pane = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              c.secondary.withValues(alpha: (accent ? .16 : .04) + light * .04),
              c.surface.withValues(alpha: highContrast ? 1 : .94),
            ),
            c.surface.withValues(alpha: highContrast ? 1 : .88),
          ],
        ),
        border: Border.all(
          color: Color.lerp(c.outlineVariant, c.secondary, .20 + light * .4)!,
        ),
      ),
      child: child,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: c.shadow.withValues(alpha: .07),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur > 0 && !highContrast
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                child: pane,
              )
            : pane,
      ),
    );
  }
}

/// Pointer-down compression, cancellation-safe release, native keyboard/focus
/// behavior. Loading and disabled both block activation. Haptics opt in.
class SpringGlassButton extends StatefulWidget {
  const SpringGlassButton({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.loading = false,
    this.haptics = false,
    this.interactiveLighting = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading, haptics, interactiveLighting;
  @override
  State<SpringGlassButton> createState() => _SpringGlassButtonState();
}

class _SpringGlassButtonState extends State<SpringGlassButton>
    with SingleTickerProviderStateMixin {
  late final LabSpring _press = LabSpring(vsync: this);
  bool get _enabled => widget.onPressed != null && !widget.loading;
  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  void _respond(bool held) => _press.retarget(
    held && _enabled ? 1 : 0,
    spring: held ? LabSpring.press : LabSpring.release,
    reduced: _reduce,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduce) _press.finish();
  }

  @override
  void didUpdateWidget(SpringGlassButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) _press.value = 0;
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _press,
    builder: (context, child) {
      final p = _press.value.clamp(0.0, 1.0);
      return Listener(
        onPointerDown: (_) => _respond(true),
        onPointerUp: (_) => _respond(false),
        onPointerCancel: (_) => _respond(false),
        child: Transform.scale(
          scale: _reduce ? 1 : 1 - .03 * _press.value,
          child: LabGlass(
            light: widget.interactiveLighting ? p : 0,
            blur: widget.interactiveLighting ? 6 : 0,
            accent: _enabled,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _enabled
                    ? () {
                        if (widget.haptics) HapticFeedback.selectionClick();
                        widget.onPressed!();
                      }
                    : null,
                onHighlightChanged: _respond,
                borderRadius: BorderRadius.circular(28),
                child: Semantics(
                  button: true,
                  enabled: _enabled,
                  liveRegion: widget.loading,
                  label: widget.loading ? '${widget.label}, loading' : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 15,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.loading
                              ? Icons.hourglass_top_rounded
                              : widget.icon,
                          size: 21,
                          color: _enabled
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).disabledColor,
                        ),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _enabled
                                  ? null
                                  : Theme.of(context).disabledColor,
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
      );
    },
  );
}

/// One continuous surface, with size/radius driven by one spring. Full-size
/// content is laid out inside a clip, so labels never reflow during a morph.
/// Actions become focusable only in the expanded state; Escape restores focus.
class ExpandingReadingPill extends StatefulWidget {
  const ExpandingReadingPill({
    super.key,
    required this.compactLabel,
    required this.storyLabel,
    required this.comicLabel,
    required this.onAction,
    this.resume = false,
  });
  final String compactLabel, storyLabel, comicLabel;
  final ValueChanged<String> onAction;
  final bool resume;
  @override
  State<ExpandingReadingPill> createState() => _ExpandingReadingPillState();
}

class _ExpandingReadingPillState extends State<ExpandingReadingPill>
    with SingleTickerProviderStateMixin {
  late final LabSpring _morph = LabSpring(vsync: this);
  final _trigger = FocusNode();
  final _close = FocusNode();
  bool _open = false;
  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  void _setOpen(bool open, {bool keyboard = false}) {
    if (open == _open) return;
    setState(() => _open = open);
    _morph.retarget(
      open ? 1 : 0,
      spring: LabSpring.expansion,
      reduced: _reduce || keyboard,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        (_open ? _close : _trigger).requestFocus();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduce) _morph.finish();
  }

  @override
  void dispose() {
    _morph.dispose();
    _trigger.dispose();
    _close.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, 420.0);
        final compactWidth = (widget.resume ? 250.0 : 145.0) * scale;
        final closedWidth = compactWidth.clamp(0.0, width);
        final closedHeight = 60.0 * scale;
        final openHeight = (widget.resume ? 238.0 : 202.0) * scale;
        return TapRegion(
          onTapOutside: (_) => _setOpen(false),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  _setOpen(false, keyboard: true),
            },
            child: SizedBox(
              height: openHeight + 12,
              child: Align(
                alignment: Alignment.topCenter,
                child: AnimatedBuilder(
                  animation: _morph,
                  builder: (context, _) {
                    final t = _morph.value.clamp(0.0, 1.0);
                    final liveWidth = closedWidth + (width - closedWidth) * t;
                    final liveHeight =
                        closedHeight + (openHeight - closedHeight) * t;
                    return SizedBox(
                      width: liveWidth,
                      height: liveHeight,
                      child: LabGlass(
                        radius: 30 + (24 - 30) * t,
                        accent: true,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              width: width,
                              height: openHeight,
                              child: IgnorePointer(
                                ignoring: !_open,
                                child: ExcludeFocus(
                                  excluding: !_open,
                                  child: ExcludeSemantics(
                                    excluding: !_open,
                                    child: Opacity(
                                      opacity: ((t - .35) / .65).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              children: [
                                                const SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    widget.resume
                                                        ? 'Bahubali'
                                                        : widget.compactLabel,
                                                    style: Theme.of(
                                                      context,
                                                    ).textTheme.titleMedium,
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Collapse',
                                                  focusNode: _close,
                                                  onPressed: () => _setOpen(
                                                    false,
                                                    keyboard:
                                                        FocusManager
                                                            .instance
                                                            .highlightMode ==
                                                        FocusHighlightMode
                                                            .traditional,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (widget.resume) ...[
                                              Text(
                                                'Page 4 of 12 · Sample progress',
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                              ),
                                              const SizedBox(height: 8),
                                              const LinearProgressIndicator(
                                                value: 1 / 3,
                                              ),
                                              const SizedBox(height: 12),
                                            ],
                                            SpringGlassButton(
                                              label: widget.storyLabel,
                                              icon: Icons.auto_stories_outlined,
                                              onPressed: () {
                                                widget.onAction(
                                                  widget.storyLabel,
                                                );
                                                _setOpen(false);
                                              },
                                            ),
                                            if (!widget.resume) ...[
                                              const SizedBox(height: 8),
                                              SpringGlassButton(
                                                label: widget.comicLabel,
                                                icon:
                                                    Icons.view_agenda_outlined,
                                                onPressed: () {
                                                  widget.onAction(
                                                    widget.comicLabel,
                                                  );
                                                  _setOpen(false);
                                                },
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                ignoring: _open,
                                child: ExcludeFocus(
                                  excluding: _open,
                                  child: ExcludeSemantics(
                                    excluding: _open,
                                    child: Opacity(
                                      opacity: (1 - t * 3).clamp(0.0, 1.0),
                                      child: TextButton(
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.only(
                                            left: 42,
                                            right: 16,
                                          ),
                                        ),
                                        focusNode: _trigger,
                                        onPressed: () => _setOpen(
                                          true,
                                          keyboard:
                                              FocusManager
                                                  .instance
                                                  .highlightMode ==
                                              FocusHighlightMode.traditional,
                                        ),
                                        child: Text(
                                          widget.compactLabel,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 16,
                              top: (closedHeight / 2 - 12) * (1 - t) + 28 * t,
                              child: IgnorePointer(
                                child: Icon(
                                  Icons.menu_book_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Three native focusable hit regions; indicator tracks drag delta without
/// snapping under the finger, then inherits release velocity into its spring.
class MagneticSelector extends StatefulWidget {
  const MagneticSelector({
    super.key,
    required this.labels,
    required this.onChanged,
  });
  final List<String> labels;
  final ValueChanged<int> onChanged;
  @override
  State<MagneticSelector> createState() => _MagneticSelectorState();
}

class _MagneticSelectorState extends State<MagneticSelector>
    with SingleTickerProviderStateMixin {
  late final LabSpring _position = LabSpring(vsync: this);
  int _selected = 0;
  bool get _reduce => MediaQuery.disableAnimationsOf(context);
  void _select(int index, {double? velocity, bool keyboard = false}) {
    setState(() => _selected = index);
    _position.retarget(
      index.toDouble(),
      spring: LabSpring.selection,
      reduced: _reduce || keyboard,
      releaseVelocity: velocity,
    );
    widget.onChanged(index);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduce) _position.finish();
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final textScale = MediaQuery.textScalerOf(
        context,
      ).scale(1).clamp(1.0, 3.0);
      final vertical = constraints.maxWidth / textScale < 250;
      final cell = constraints.maxWidth / 3;
      final height = vertical ? 3 * 54.0 * textScale : 78.0 * textScale;
      return GestureDetector(
        onHorizontalDragStart: vertical ? null : (_) => _position.stop(),
        onHorizontalDragUpdate: vertical
            ? null
            : (d) {
                _position.value = (_position.value + d.delta.dx / cell).clamp(
                  0.0,
                  2.0,
                );
              },
        onHorizontalDragEnd: vertical
            ? null
            : (d) {
                final velocity = d.velocity.pixelsPerSecond.dx / cell;
                final target = (_position.value + velocity * .08).round().clamp(
                  0,
                  2,
                );
                _select(target, velocity: velocity.clamp(-6.0, 6.0));
              },
        onHorizontalDragCancel: vertical ? null : () => _select(_selected),
        child: LabGlass(
          child: SizedBox(
            height: height,
            child: AnimatedBuilder(
              animation: _position,
              builder: (context, _) => Stack(
                children: [
                  Positioned(
                    left: vertical
                        ? 4
                        : 4 + cell * _position.value.clamp(0.0, 2.0),
                    top: vertical
                        ? 4 + height / 3 * _position.value.clamp(0.0, 2.0)
                        : 4,
                    height: vertical ? height / 3 - 8 : height - 8,
                    width: vertical ? constraints.maxWidth - 8 : cell - 8,
                    child: LabGlass(
                      accent: true,
                      radius: 24,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Flex(
                    direction: vertical ? Axis.vertical : Axis.horizontal,
                    children: List.generate(
                      3,
                      (i) => Expanded(
                        child: Semantics(
                          selected: i == _selected,
                          child: TextButton(
                            onPressed: () => _select(
                              i,
                              keyboard:
                                  FocusManager.instance.highlightMode ==
                                  FocusHighlightMode.traditional,
                            ),
                            style: TextButton.styleFrom(
                              minimumSize: Size(
                                vertical ? constraints.maxWidth : cell,
                                vertical ? height / 3 : height,
                              ),
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.onSurface,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  [
                                    Icons.auto_stories_outlined,
                                    Icons.view_agenda_outlined,
                                    Icons.favorite_border_rounded,
                                  ][i],
                                  color: i == _selected
                                      ? Theme.of(context).colorScheme.primary
                                      : null,
                                  size: 20,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  widget.labels[i],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: i == _selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
