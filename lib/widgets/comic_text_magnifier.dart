import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'comic_magnifier_artwork_zones.dart';

enum ComicTextKind { caption, dialogue }

enum ComicMagnifierIconState { idle, textReading, artworkZoom }

/// Actual laid-out overlay bounds, after FittedBox and artwork zoom transforms.
@immutable
class ComicTextTarget {
  const ComicTextTarget({
    required this.id,
    required this.text,
    required this.bounds,
    required this.kind,
    this.speaker = '',
  });
  final Object id;
  final String text, speaker;
  final Rect bounds;
  final ComicTextKind kind;
}

double _distance(Offset point, Rect rect) =>
    (point -
            Offset(
              point.dx.clamp(rect.left, rect.right),
              point.dy.clamp(rect.top, rect.bottom),
            ))
        .distance;

/// Hysteresis keeps a selected box until another is meaningfully closer.
ComicTextTarget? selectComicText(
  Offset point,
  List<ComicTextTarget> targets, {
  Object? previousId,
  double tolerance = 30,
}) {
  ComicTextTarget? closest, previous;
  var best = double.infinity;
  for (final target in targets) {
    if (target.id == previousId) previous = target;
    final distance = _distance(point, target.bounds);
    if (distance <= tolerance && distance < best) {
      closest = target;
      best = distance;
    }
  }
  if (previous != null) {
    final distance = _distance(point, previous.bounds);
    if (distance <= tolerance + 12 &&
        (closest == null || distance <= best + 12)) {
      return previous;
    }
  }
  return closest;
}

double _area(Rect rect) => rect.isEmpty ? 0 : rect.width * rect.height;

/// The viewport is the reader's non-interactive viewing area. Exclusions are
/// hard constraints over the ENTIRE painted rectangle, including glyphs/rim.
Rect? placeComicLens({
  required Rect viewport,
  required Size size,
  required Offset finger,
  required Rect target,
  List<Rect> protected = const [],
  List<Rect> artwork = const [],
  List<Rect> textBounds = const [],
  List<Rect> safePockets = const [],
  List<Rect> excluded = const [],
  Rect? previous,
  bool allowArtworkOverlap = false,
}) {
  final safe = viewport.deflate(8);
  if (size.width > safe.width || size.height > safe.height) return null;
  Rect clamp(Offset p) => Rect.fromLTWH(
    p.dx.clamp(safe.left, safe.right - size.width),
    p.dy.clamp(safe.top, safe.bottom - size.height),
    size.width,
    size.height,
  );
  // Search around the actual source, never around distant panel/screen corners.
  // Mask-edge candidates recover narrow authored gaps without a page-wide grid.
  final maxGap = 64 + _distance(target.center, safe);
  final regions = [...protected.map((r) => r.inflate(3)), ...excluded];
  final xs = <double>[
    target.center.dx - size.width / 2,
    target.left,
    target.right - size.width,
    for (final r in regions) ...[r.left - size.width, r.right],
  ];
  final above = <Rect>[];
  final below = <Rect>[];
  for (final x in xs) {
    for (final y in [
      target.top - size.height - 12,
      target.top - size.height - 8,
      for (final r in regions) ...[r.top - size.height, r.bottom],
    ]) {
      final r = clamp(Offset(x, y));
      final gap = target.top - r.bottom;
      if (gap >= -.000001 &&
          gap <= maxGap &&
          r.right >= target.left &&
          r.left <= target.right) {
        above.add(r);
      }
    }
    for (final y in [
      target.bottom + 12,
      target.bottom + 8,
      for (final r in regions) ...[r.bottom, r.top - size.height],
    ]) {
      final r = clamp(Offset(x, y));
      final gap = r.top - target.bottom;
      if (gap >= -.000001 &&
          gap <= maxGap &&
          r.right >= target.left &&
          r.left <= target.right) {
        below.add(r);
      }
    }
  }
  final alongside =
      <Rect>[
            for (final x in [target.left - size.width - 12, target.right + 12])
              for (final y in [
                target.center.dy - size.height / 2,
                target.top,
                target.bottom - size.height,
              ])
                clamp(Offset(x, y)),
          ]
          .where(
            (r) =>
                !r.overlaps(target) &&
                _distance(target.center, r) <=
                    math.max(target.width, target.height) / 2 + 64,
          )
          .toList();
  double score(Rect rect) {
    var value = _distance(target.center, rect) * 5;
    final gap = rect.bottom <= target.top
        ? target.top - rect.bottom
        : rect.top - target.bottom;
    if (gap >= -.000001 && gap < 12) value += (12 - gap) * 8;
    value += (rect.center.dx - target.center.dx).abs() * .2;
    value +=
        _area(rect.intersect(Rect.fromCircle(center: finger, radius: 24))) * 4;
    for (final pocket in safePockets) {
      value -= math.min(20, _area(rect.intersect(pocket)) * .01);
    }
    for (final text in textBounds) {
      value += _area(rect.intersect(text.inflate(2))) * .8;
    }
    for (final mask in protected) {
      value += _area(rect.intersect(mask.inflate(3))) * 24;
    }
    for (final panel in artwork) {
      value += _area(rect.intersect(panel)) * .015;
    }
    if (previous != null) {
      value += math.min(30, (rect.center - previous.center).distance * .1);
    }
    return value;
  }

  Rect? bestIn(List<Rect> candidates) {
    Rect? best;
    var bestScore = double.infinity;
    for (final r in candidates) {
      if ((!allowArtworkOverlap &&
              regions.take(protected.length).any((e) => e.overlaps(r))) ||
          excluded.any((e) => e.overlaps(r))) {
        continue;
      }
      final value = score(r);
      if (value < bestScore) {
        best = r;
        bestScore = value;
      }
    }
    return best;
  }

  // Above, then below, then alongside. On a genuinely crowded page prefer the
  // least critical-art overlap among these SAME nearby positions.
  return allowArtworkOverlap
      ? bestIn([...above, ...below, ...alongside])
      : bestIn(above) ?? bestIn(below) ?? bestIn(alongside);
}

class _Registry {
  int targetRevision = 0;
  final targets = <_TargetBox>{};
  final panels = <_PanelBox>{};
  final viewingAreas = <_ViewingAreaBox>{};
}

/// Layout-preserving registration of the area above the navigation lane.
/// Keeping the entire animated rectangle inside this convex region also keeps
/// every intermediate frame clear of navigation, indicator and system areas.
class ComicMagnifierViewingArea extends StatelessWidget {
  const ComicMagnifierViewingArea({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      _ViewingAreaRegistration(child: ClipRect(child: child));
}

class _ViewingAreaRegistration extends SingleChildRenderObjectWidget {
  const _ViewingAreaRegistration({required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _ViewingAreaBox(_Scope.of(context)?.registry);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    final box = renderObject as _ViewingAreaBox;
    box.registry?.viewingAreas.remove(box);
    box.registry = _Scope.of(context)?.registry;
    if (box.attached) {
      box.registry?.viewingAreas.add(box);
    }
  }
}

class _ViewingAreaBox extends RenderProxyBox {
  _ViewingAreaBox(this.registry);
  _Registry? registry;
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    registry?.viewingAreas.add(this);
  }

  @override
  void detach() {
    registry?.viewingAreas.remove(this);
    super.detach();
  }
}

class _Scope extends InheritedWidget {
  const _Scope({
    required this.registry,
    required this.pageId,
    required this.onRead,
    required super.child,
  });
  final _Registry registry;
  final String pageId;
  final ValueChanged<Object> onRead;
  static _Scope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scope>();
  @override
  bool updateShouldNotify(_Scope oldWidget) =>
      oldWidget.registry != registry || oldWidget.pageId != pageId;
}

/// Wrap the painted box itself, inside its existing layout constraints.
class ComicMagnifierTarget extends StatelessWidget {
  const ComicMagnifierTarget({
    super.key,
    required this.pageId,
    required this.id,
    required this.text,
    required this.kind,
    this.speaker = '',
    required this.child,
  });
  final String pageId, text, speaker;
  final Object id;
  final ComicTextKind kind;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = _Scope.of(context);
    return _TargetRegistration(
      data: this,
      child: scope == null || scope.pageId != pageId || text.trim().isEmpty
          ? child
          : TapRegion(
              groupId: scope.registry,
              child: FocusableActionDetector(
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      scope.onRead(id);
                      return null;
                    },
                  ),
                },
                child: Builder(
                  builder: (context) {
                    final focus = Focus.of(context);
                    void read() {
                      focus.requestFocus();
                      scope.onRead(id);
                    }

                    return Semantics(
                      button: true,
                      label: speaker.isEmpty ? text : '$speaker. $text',
                      hint: 'comic_read_enlarged'.tr,
                      onTap: read,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: read,
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border:
                                focus.hasFocus &&
                                    FocusManager.instance.highlightMode ==
                                        FocusHighlightMode.traditional
                                ? Border.all(color: AppColors.gold, width: 2)
                                : null,
                          ),
                          child: child,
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

class _TargetRegistration extends SingleChildRenderObjectWidget {
  const _TargetRegistration({required this.data, required super.child});
  final ComicMagnifierTarget data;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _TargetBox(_Scope.of(context)?.registry, data);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    (renderObject as _TargetBox).update(_Scope.of(context)?.registry, data);
  }
}

class _TargetBox extends RenderProxyBox {
  _TargetBox(this.registry, this.data);
  _Registry? registry;
  ComicMagnifierTarget data;
  void update(_Registry? next, ComicMagnifierTarget value) {
    registry?.targetRevision++;
    next?.targetRevision++;
    registry?.targets.remove(this);
    registry = next;
    data = value;
    if (attached) registry?.targets.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    registry?.targets.add(this);
    registry?.targetRevision++;
  }

  @override
  void performLayout() {
    final before = hasSize ? size : null;
    super.performLayout();
    if (before != size) registry?.targetRevision++;
  }

  @override
  void detach() {
    registry?.targets.remove(this);
    registry?.targetRevision++;
    super.detach();
  }
}

class ComicMagnifierPanel extends SingleChildRenderObjectWidget {
  const ComicMagnifierPanel({
    super.key,
    required this.pageId,
    required this.panel,
    required super.child,
  });
  final String pageId;
  final ComicPanel panel;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _PanelBox(_Scope.of(context)?.registry, this);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    (renderObject as _PanelBox).update(_Scope.of(context)?.registry, this);
  }
}

class _PanelBox extends RenderProxyBox {
  _PanelBox(this.registry, this.data);
  _Registry? registry;
  ComicMagnifierPanel data;
  void update(_Registry? next, ComicMagnifierPanel value) {
    registry?.panels.remove(this);
    registry = next;
    data = value;
    if (attached) registry?.panels.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    registry?.panels.add(this);
  }

  @override
  void detach() {
    registry?.panels.remove(this);
    super.detach();
  }
}

/// A transient overlay above the existing reader. Pointer changes rebuild only
/// this overlay; the page/curl child retains its widget identity during motion.
class ComicTextMagnifier extends StatefulWidget {
  const ComicTextMagnifier({
    super.key,
    required this.pageId,
    required this.onActiveChanged,
    this.artworkZoomEnabled = false,
    this.onToggleArtworkZoom,
    this.locale,
    required this.child,
  });
  final String pageId;
  final Locale? locale;
  final ValueChanged<bool> onActiveChanged;
  final bool artworkZoomEnabled;
  final VoidCallback? onToggleArtworkZoom;
  final Widget child;
  @override
  State<ComicTextMagnifier> createState() => _ComicTextMagnifierState();
}

class _ComicTextMagnifierState extends State<ComicTextMagnifier>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _registry = _Registry();
  final _stageKey = GlobalKey();
  late final AnimationController _dockAnimation;
  final _handleMotion = ValueNotifier<Offset>(Offset.zero);
  late final Listenable _handleChanges;
  late final AnimationController _recognition;
  late final Animation<double> _rippleOpacity;
  late final Animation<double> _rippleRadius;
  List<ComicTextTarget>? _gestureTargets;
  int _targetRevision = -1;
  Object? _recognizedId;
  int? _selectionFrame;
  late final AnimationController _fade;
  late final AnimationController _readingMotion;
  late final Animation<double> _readingOpacity;
  late final Animation<double> _readingScale;
  final _readingScroll = ScrollController(keepScrollOffset: false);
  ComicTextTarget? _readingTarget;
  bool _readingOpen = false;
  Widget? _lastLens;
  Object? _placementTargetId;
  bool _artworkFallback = false;
  bool _unavoidableArtworkOverlap = false;
  bool _dockPending = false;
  late ComicMagnifierDock _dock;
  Rect? _dockBounds;
  bool _boundsQueued = false;
  bool _dragged = false;
  double _touchSlop = kTouchSlop;
  bool _quickTap = false, _tapReady = false;
  Timer? _pressDeadline, _tapGuard;
  Offset _down = Offset.zero;
  Offset? _finger;
  Offset _dockFrom = Offset.zero;
  Offset _grab = Offset.zero;
  int? _pointer;
  ComicTextTarget? _selected;
  double _readOrigin = 0;
  double _readProgress = 0;
  double _renderedReadProgress = 0;
  Rect? _placement;
  bool _animatePlacement = true;
  bool _placementDirty = true;
  Size? _lastSize;
  Locale? _lastLocale;
  TextScaler? _lastScaler;
  Brightness? _lastBrightness;
  bool? _lastReduced;
  ComicLensMetrics? _metrics;
  String? _metricsText, _metricsSpeaker;
  TextStyle? _metricsStyle;
  TextStyle? _measuredStyle;
  TextScaler? _metricsScaler;
  Size? _metricsViewport;
  bool _resetQueued = false;
  static const handleSize = 48.0;
  bool get _active => _pointer != null;
  RenderBox get _stage =>
      _stageKey.currentContext!.findRenderObject()! as RenderBox;
  bool get _reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dock = Get.isRegistered<SettingsService>()
        ? Get.find<SettingsService>().comicMagnifierDock
        : const ComicMagnifierDock();
    _dockAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _handleChanges = Listenable.merge([_dockAnimation, _handleMotion]);
    _recognition = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
      value: 1,
    );
    _rippleOpacity = Tween<double>(begin: .78, end: 0).animate(_recognition);
    _rippleRadius = Tween<double>(
      begin: 22,
      end: 31,
    ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(_recognition);
    _fade =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 150),
          reverseDuration: const Duration(milliseconds: 110),
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && mounted) {
            final dockHandle = _dockPending;
            setState(() {
              _lastLens = null;
              _dockPending = false;
            });
            if (dockHandle && !_active) _dockAnimation.forward(from: 0);
          }
        });
    _readingMotion =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
          reverseDuration: const Duration(milliseconds: 170),
        )..addStatusListener((status) {
          if (status == AnimationStatus.dismissed && _readingTarget != null) {
            setState(() => _readingTarget = null);
          }
        });
    _readingOpacity = _readingMotion.drive(
      CurveTween(curve: Curves.easeOutCubic),
    );
    _readingScale = _readingOpacity.drive(Tween(begin: .96, end: 1.0));
  }

  @override
  void didUpdateWidget(ComicTextMagnifier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageId != widget.pageId ||
        oldWidget.locale != widget.locale ||
        oldWidget.artworkZoomEnabled != widget.artworkZoomEnabled) {
      _queueReset();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = widget.locale ?? Localizations.localeOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final brightness = Theme.of(context).brightness;
    final reduced = _reduced;
    if (_lastLocale != null &&
        (_lastLocale != locale ||
            _lastScaler != scaler ||
            _lastBrightness != brightness ||
            _lastReduced != reduced ||
            !TickerMode.valuesOf(context).enabled)) {
      _queueReset();
    }
    _lastLocale = locale;
    _lastScaler = scaler;
    _lastBrightness = brightness;
    _lastReduced = reduced;
  }

  void _queueReset() {
    if (_resetQueued ||
        (!_active && _lastLens == null && _readingTarget == null)) {
      return;
    }
    _resetQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resetQueued = false;
      if (mounted) _reset();
    });
  }

  @override
  void didChangeMetrics() => _reset();
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _reset();
  }

  void _reset() {
    _dismissReading(immediate: true);
    _finish(cancelled: true);
  }

  void _readTarget(Object id) {
    if (_active || _resetQueued || (_readingOpen && _readingTarget?.id == id)) {
      return;
    }
    // An artwork transform can change without rebuilding the registered text.
    _gestureTargets = null;
    final target = _targets().where((target) => target.id == id).firstOrNull;
    final area = _registry.viewingAreas
        .where((box) => box.attached && box.hasSize)
        .firstOrNull;
    final viewport = Offset.zero & _stage.size;
    final viewing = area == null ? viewport : _rect(area).intersect(viewport);
    if (target == null ||
        !viewing.overlaps(target.bounds) ||
        viewing.width <= 48 ||
        viewing.height <= 80) {
      return;
    }
    setState(() {
      _readingTarget = target;
      _readingOpen = true;
      _lastLens = null;
    });
    if (_reduced) {
      _readingMotion.value = 1;
    } else if (!_readingMotion.isCompleted) {
      _readingMotion.forward();
    }
  }

  void _dismissReading({bool immediate = false}) {
    if (_readingTarget == null || (!_readingOpen && !immediate)) return;
    final snap = immediate || _reduced;
    setState(() {
      _readingOpen = false;
      if (snap) _readingTarget = null;
    });
    if (snap) {
      _readingMotion.value = 0;
    } else {
      _readingMotion.reverse();
    }
  }

  @override
  void dispose() {
    _pointer = null;
    _finger = null;
    WidgetsBinding.instance.removeObserver(this);
    _dockAnimation.dispose();
    _handleMotion.dispose();
    _recognition.dispose();
    _pressDeadline?.cancel();
    _tapGuard?.cancel();
    _cancelSelectionFrame();
    _fade.dispose();
    _readingMotion.dispose();
    _readingScroll.dispose();
    // No OverlayEntry, timer, image or outstanding pointer callback is retained.
    super.dispose();
  }

  // This is the available TOUCH rectangle, not the artwork's page rectangle.
  // The registered viewing area excludes the header and bottom control lane.
  Rect _bounds(Size size) =>
      (_dockBounds ?? (Offset.zero & size)).intersect(Offset.zero & size);
  Offset _rest(Size size) {
    final bounds = _bounds(size);
    final bottom = math.max(bounds.top, bounds.bottom - handleSize);
    return Offset(
      _dock.right
          ? math.max(bounds.left, bounds.right - handleSize)
          : bounds.left,
      bounds.top + (bottom - bounds.top) * _dock.normalizedY,
    );
  }

  Offset _clamp(Offset p, Size size) {
    final bounds = _bounds(size);
    return Offset(
      p.dx.clamp(bounds.left, math.max(bounds.left, bounds.right - handleSize)),
      p.dy.clamp(bounds.top, math.max(bounds.top, bounds.bottom - handleSize)),
    );
  }

  void _refreshDockBounds() {
    if (_boundsQueued) return;
    _boundsQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _boundsQueued = false;
      if (!mounted) return;
      final area = _registry.viewingAreas
          .where((r) => r.attached && r.hasSize)
          .firstOrNull;
      final viewport = Offset.zero & _stage.size;
      final viewing = area == null ? viewport : _rect(area).intersect(viewport);
      final bounds = Rect.fromLTRB(
        8,
        viewing.top + 2,
        math.max(8 + handleSize, _stage.size.width - 8),
        math.max(viewing.top + 2 + handleSize, viewing.bottom - 4),
      ).intersect(viewport);
      if (_dockBounds != bounds) {
        setState(() {
          _dockBounds = bounds;
          _placementDirty = true;
        });
      }
    });
  }

  Offset _handle(Size size) => _finger == null
      ? (_dockPending
            ? _clamp(_dockFrom, size)
            : _dockAnimation.isAnimating
            ? _clamp(
                Offset.lerp(
                  _dockFrom,
                  _rest(size),
                  Curves.easeOutCubic.transform(_dockAnimation.value),
                )!,
                size,
              )
            : _rest(size))
      : _clamp(_finger! - _grab, size);

  Rect _rect(RenderBox box, [Rect? local]) => MatrixUtils.transformRect(
    box.getTransformTo(_stage),
    local ?? Offset.zero & box.size,
  );
  // The reader freezes curl/pan/zoom during this gesture; page, locale,
  // lifecycle and viewport changes cancel it. Snapshot transformed geometry
  // after its first active layout, rather than walking every render box/frame.
  List<ComicTextTarget> _targets() {
    if (_gestureTargets != null &&
        _targetRevision == _registry.targetRevision) {
      return _gestureTargets!;
    }
    _targetRevision = _registry.targetRevision;
    return _gestureTargets = [
      for (final box in _registry.targets)
        if (box.attached &&
            box.hasSize &&
            box.data.pageId == widget.pageId &&
            box.data.text.trim().isNotEmpty)
          ComicTextTarget(
            id: box.data.id,
            text: box.data.text,
            speaker: box.data.speaker,
            kind: box.data.kind,
            bounds: _rect(box),
          ),
    ];
  }

  void _start(PointerDownEvent event) {
    if (_active) {
      _quickTap = false;
      return;
    }
    _dismissReading(immediate: true);
    _tapReady = false;
    _quickTap = true;
    _touchSlop = computeHitSlop(
      event.kind,
      MediaQuery.gestureSettingsOf(context),
    );
    _pressDeadline?.cancel();
    _pressDeadline = Timer(kLongPressTimeout, () => _quickTap = false);
    _gestureTargets = null;
    final point = _stage.globalToLocal(event.position);
    _grab = point - _handle(_stage.size);
    _dockAnimation.stop();
    setState(() {
      _pointer = event.pointer;
      _dockPending = false;
      _dragged = false;
      _down = point;
      _finger = point;
      _selected = null;
      _placement = null;
      _placementDirty = true;
      _recognizedId = null;
      _lastLens = null;
    });
    _fade.value = 0;
    widget.onActiveChanged(true);
  }

  void _move(Offset global) {
    if (!mounted || !_active || _resetQueued) return;
    final point = _stage.globalToLocal(global);
    if (!_dragged) {
      if ((point - _down).distance <= _touchSlop) return;
      _dragged = true;
      _quickTap = false;
      _pressDeadline?.cancel();
    }
    _finger = point;
    // Painting/hit testing follows the latest event directly. No interpolation
    // or Stack relayout is needed while the finger is down.
    _handleMotion.value = _clamp(point - _grab, _stage.size);
    // Pointer devices can emit several samples per rendered frame. Selection
    // needs only the latest sample, before that frame's build/layout/paint.
    _selectionFrame ??= WidgetsBinding.instance.scheduleFrameCallback((_) {
      _selectionFrame = null;
      _updateSelection();
    });
  }

  void _cancelSelectionFrame() {
    if (_selectionFrame != null) {
      WidgetsBinding.instance.cancelFrameCallbackWithId(_selectionFrame!);
      _selectionFrame = null;
    }
  }

  void _updateSelection() {
    if (!mounted || !_active || _resetQueued) return;
    final point = _finger!;
    final viewport = Offset.zero & _stage.size;
    final targets = _targets()
        .where((t) => viewport.overlaps(t.bounds))
        .toList();
    final selected = _dragged
        ? selectComicText(point, targets, previousId: _selected?.id)
        : null;
    final changed = selected?.id != _selected?.id;
    if (changed) {
      // Entering the magnetic radius from the side is still target acquisition,
      // not a request to advance a long passage. Anchor at its reading centre.
      _readOrigin = selected?.bounds.center.dx ?? point.dx;
      _readProgress = 0;
    } else if (selected != null) {
      _readProgress =
          ((point.dx - _readOrigin) / math.max(40, selected.bounds.width * .5))
              .clamp(0.0, 1.0);
    }
    final geometryChanged =
        selected?.bounds != _selected?.bounds ||
        selected?.text != _selected?.text ||
        selected?.speaker != _selected?.speaker;
    final handle = _handle(_stage.size) & const Size(handleSize, handleSize);
    final blocked = _placement?.overlaps(handle.inflate(3)) ?? false;
    final readingChanged =
        (_metrics?.overflow ?? 0) > .1 &&
        (_renderedReadProgress - _readProgress).abs() > .001;
    if (changed || geometryChanged || blocked || readingChanged) {
      setState(() {
        _selected = selected;
        _placementDirty =
            _placementDirty || changed || geometryChanged || blocked;
        if (selected == null) _placement = null;
      });
    }
    if (selected != null && selected.id != _recognizedId) {
      _recognizedId = selected.id;
      if (!_reduced) _recognition.forward(from: 0);
    }
    if (!changed) return;
    if (selected != null) {
      if (_reduced) {
        _fade.value = 1;
      } else {
        _fade.forward();
      }
    } else if (_lastLens != null) {
      if (_reduced) {
        _fade.value = 0;
      } else {
        _fade.reverse();
      }
    }
  }

  void _finish({bool cancelled = false}) {
    if (!mounted || (!_active && _lastLens == null)) return;
    final wasActive = _active;
    _tapReady = wasActive && !cancelled && !_dragged && _quickTap;
    _quickTap = false;
    _pressDeadline?.cancel();
    if (cancelled || _dragged) {
      _tapGuard?.cancel();
      _tapGuard = null;
    }
    _cancelSelectionFrame();
    _recognition.stop();
    _recognition.value = 1;
    _recognizedId = null;
    _gestureTargets = null;
    final size = _lastSize ?? _stage.size;
    _dockFrom = _handle(size);
    final shouldDock = wasActive && _dragged && !cancelled;
    if (shouldDock) {
      final bounds = _bounds(size);
      final travel = math.max(0.0, bounds.height - handleSize);
      _dock = ComicMagnifierDock(
        right: _dockFrom.dx + handleSize / 2 >= bounds.center.dx,
        normalizedY: travel == 0
            ? 0
            : ((_dockFrom.dy - bounds.top) / travel).clamp(0.0, 1.0),
      );
      if (Get.isRegistered<SettingsService>()) {
        Get.find<SettingsService>().saveComicMagnifierDock(_dock);
      }
    }
    final animate = shouldDock && !_reduced;
    setState(() {
      _pointer = null;
      _finger = null;
      _selected = null;
      _placement = null;
      _placementTargetId = null;
      _dockPending = animate && _fade.value > 0;
      if (cancelled || _reduced || !shouldDock) _lastLens = null;
    });
    if (wasActive) widget.onActiveChanged(false);
    if (animate) {
      _fade.reverse();
      // Let the popup clear the short docking path before moving the handle.
      if (!_dockPending) _dockAnimation.forward(from: 0);
    } else {
      _fade.value = 0;
      _dockAnimation.stop();
    }
  }

  void _tap() {
    // TapGestureRecognizer rejects drags using the same device touch slop.
    // The Listener has already finished its pointer before onTap is dispatched.
    if (!_tapReady) return;
    _tapReady = false;
    _toggleArtworkZoom();
  }

  void _toggleArtworkZoom() {
    if (_active ||
        _tapGuard?.isActive == true ||
        widget.onToggleArtworkZoom == null) {
      return;
    }
    // Act on the first tap immediately; suppress its double-tap partner instead
    // of delaying every single tap by the double-tap recognition timeout.
    _tapGuard = Timer(kDoubleTapTimeout, () => _tapGuard = null);
    widget.onToggleArtworkZoom!();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final locale = widget.locale ?? Localizations.localeOf(context);
    final iconState = _selected != null && _dragged
        ? ComicMagnifierIconState.textReading
        : widget.artworkZoomEnabled && !(_active && _dragged)
        ? ComicMagnifierIconState.artworkZoom
        : ComicMagnifierIconState.idle;
    final hint = switch ((locale.languageCode, iconState)) {
      ('kn', ComicMagnifierIconState.textReading) =>
        'ಪಠ್ಯ ಓದುತ್ತಿದ್ದೀರಿ. ಮುಚ್ಚಲು ಬೆರಳನ್ನು ಬಿಡಿ.',
      ('hi', ComicMagnifierIconState.textReading) =>
        'बड़ा पाठ पढ़ रहे हैं। हटाने के लिए उंगली उठाएँ।',
      (_, ComicMagnifierIconState.textReading) =>
        'Reading enlarged text. Lift your finger to dismiss.',
      ('kn', ComicMagnifierIconState.artworkZoom) =>
        'ಚಿತ್ರ ಜೂಮ್ ಸಕ್ರಿಯವಾಗಿದೆ. ಮರುಹೊಂದಿಸಲು ತಟ್ಟಿ; ಪಠ್ಯ ಓದಲು ಎಳೆಯಿರಿ.',
      ('hi', ComicMagnifierIconState.artworkZoom) =>
        'चित्र ज़ूम चालू है। रीसेट करने के लिए टैप करें; पाठ पढ़ने के लिए खींचें।',
      (_, ComicMagnifierIconState.artworkZoom) =>
        'Artwork zoom enabled. Tap to reset; drag toward text to read.',
      ('kn', _) => 'ಚಿತ್ರ ದೊಡ್ಡದಾಗಿಸಲು ತಟ್ಟಿ; ಪಠ್ಯ ದೊಡ್ಡದಾಗಿ ಓದಲು ಎಳೆಯಿರಿ.',
      ('hi', _) => 'चित्र ज़ूम के लिए टैप करें; बड़ा पाठ पढ़ने के लिए खींचें।',
      _ => 'Tap to zoom artwork; drag toward comic text to read it larger',
    };
    return _Scope(
      registry: _registry,
      pageId: widget.pageId,
      onRead: _readTarget,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _refreshDockBounds();
          if (_lastSize != null && _lastSize != size) _queueReset();
          _lastSize = size;
          final target = _resetQueued ? null : _selected;
          final targets = target == null ? <ComicTextTarget>[] : _targets();
          final area = _registry.viewingAreas
              .where((r) => r.attached && r.hasSize)
              .firstOrNull;
          final viewing = area == null
              ? Offset.zero & size
              : _rect(area).intersect(Offset.zero & size);
          final panels =
              _registry.panels
                  .where(
                    (p) =>
                        p.attached &&
                        p.hasSize &&
                        p.data.pageId == widget.pageId,
                  )
                  .toList()
                ..sort((a, b) => _rect(a).top.compareTo(_rect(b).top));
          List<ComicOverlayZone> authoredZones(_PanelBox p) =>
              p.data.panel.magnifierAvoidZones.isNotEmpty
              ? p.data.panel.magnifierAvoidZones
              : comicMagnifierArtworkZones(widget.pageId, panels.indexOf(p));
          Rect zone(_PanelBox p, ComicOverlayZone z) => _rect(
            p,
            Rect.fromLTWH(
              p.size.width * z.left,
              p.size.height * z.top,
              p.size.width * z.width,
              p.size.height * z.height,
            ),
          );
          var style = AppFonts.body(
            locale,
            base: TextStyle(
              inherit: false,
              fontSize: viewing.width >= 380 ? 21 : 20,
              height: 1.36,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFFAFCFF),
              shadows: [
                Shadow(
                  color: Colors.black.withValues(alpha: .55),
                  blurRadius: 3,
                  offset: const Offset(0, .8),
                ),
              ],
            ),
          );
          final scaler = MediaQuery.textScalerOf(context);
          // Fit the popup around the held handle without changing the page.
          final readingViewport = target == null
              ? viewing.size
              : Size(
                  viewing.width,
                  math.min(
                    viewing.height,
                    math.max(
                      96.0,
                      math.max(
                            target.bounds.center.dy - viewing.top,
                            viewing.bottom - target.bounds.center.dy,
                          ) -
                          handleSize -
                          16,
                    ),
                  ),
                );
          if (target != null &&
              (_metricsText != target.text ||
                  _metricsSpeaker != target.speaker ||
                  _metricsStyle != style ||
                  _metricsScaler != scaler ||
                  _metricsViewport != readingViewport)) {
            _metricsText = target.text;
            _metricsSpeaker = target.speaker;
            _metricsStyle = style;
            _metricsScaler = scaler;
            _metricsViewport = readingViewport;
            _placementDirty = true;
            _metrics = ComicLensMetrics.measure(
              text: target.text,
              speaker: target.speaker,
              style: style,
              scaler: scaler,
              viewport: readingViewport,
              direction: Directionality.of(context),
            );
            _measuredStyle = style;
            // Keep a short dialogue inline when the extra point would force
            // its speaker onto a separate row. Both sizes remain comfortable.
            if (style.fontSize == 21 &&
                target.speaker.isNotEmpty &&
                !_metrics!.inlineSpeaker) {
              final compactStyle = style.copyWith(fontSize: 20);
              final compact = ComicLensMetrics.measure(
                text: target.text,
                speaker: target.speaker,
                style: compactStyle,
                scaler: scaler,
                viewport: readingViewport,
                direction: Directionality.of(context),
              );
              if (compact.inlineSpeaker) {
                _metrics = compact;
                _measuredStyle = compactStyle;
              }
            }
          }
          style = _measuredStyle ?? style;
          var measure = target == null ? null : _metrics;
          if (target != null && measure != null && _placementDirty) {
            final preferredMetrics = measure;
            final oldPlacement = _placement;
            final prior = _placementTargetId == target.id ? _placement : null;
            final handle = (_handle(size) & const Size(handleSize, handleSize))
                .inflate(3);
            final avoid = <Rect>[
              for (final p in panels)
                if (authoredZones(p).isEmpty)
                  _rect(p).intersect(viewing)
                else
                  for (final z in authoredZones(p))
                    zone(p, z).intersect(viewing),
            ].where((r) => !r.isEmpty).toList();
            final critical = <Rect>[
              for (var i = 0; i < panels.length; i++)
                for (final z
                    in panels[i].data.panel.magnifierAvoidZones.isNotEmpty
                        ? panels[i].data.panel.magnifierAvoidZones
                        : comicMagnifierCriticalZones(widget.pageId, i))
                  zone(panels[i], z).intersect(viewing),
            ].where((r) => !r.isEmpty).toList();
            final faces = <Rect>[
              for (var i = 0; i < panels.length; i++)
                for (final z
                    in panels[i].data.panel.magnifierAvoidZones.isNotEmpty
                        ? panels[i].data.panel.magnifierAvoidZones
                        : comicMagnifierFaceZones(widget.pageId, i))
                  zone(panels[i], z).intersect(viewing),
            ].where((r) => !r.isEmpty).toList();
            Rect? locate(
              List<Rect> masks, {
              bool allowOverlap = false,
              ComicLensMetrics? metrics,
            }) => placeComicLens(
              viewport: viewing,
              size: (metrics ?? preferredMetrics).size,
              finger: _finger!,
              target: target.bounds,
              previous: prior,
              excluded: [handle],
              artwork: avoid,
              textBounds: [for (final t in targets) t.bounds],
              protected: masks,
              allowArtworkOverlap: allowOverlap,
              safePockets: [
                for (final p in panels)
                  for (final z in p.data.panel.magnifierSafeZones) zone(p, z),
              ],
            );
            // Character silhouettes are a soft preference. Reviewed faces,
            // idols and gestures remain hard constraints before any fallback.
            // All searches stay adjacent to this source (above/below first).
            _placement = locate(critical);
            if (style.fontSize == 21 && _placement == null) {
              final compactStyle = style.copyWith(fontSize: 20);
              final compactMetrics = ComicLensMetrics.measure(
                text: target.text,
                speaker: target.speaker,
                style: compactStyle,
                scaler: scaler,
                viewport: readingViewport,
                direction: Directionality.of(context),
              );
              final compact = locate(critical, metrics: compactMetrics);
              if (compact != null) {
                measure = compactMetrics;
                _metrics = compactMetrics;
                _measuredStyle = compactStyle;
                style = compactStyle;
                _placement = compact;
              }
            }
            if (_placement == null) {
              // Where a full passage cannot fit beside its source without
              // hiding expressions, reuse progressive reading in the largest
              // locally safe window. Keep 20 px type and the complete string.
              final compactStyle = style.copyWith(fontSize: 20);
              final widths = <double>{
                readingViewport.width,
                for (final face in faces)
                  if ((face.center.dy - target.bounds.center.dy).abs() < 150)
                    for (final width in [
                      viewing.right - 8 - face.right - 3,
                      face.left - 3 - viewing.left - 8,
                    ])
                      if (width >= 180)
                        math.min(readingViewport.width, width + 16),
                for (final left in faces)
                  for (final right in faces)
                    if (left.right < right.left &&
                        left.top < right.bottom &&
                        right.top < left.bottom &&
                        (left.center.dy - target.bounds.center.dy).abs() <
                            150 &&
                        right.left - left.right - 6 >= 180)
                      math.min(
                        readingViewport.width,
                        right.left - left.right + 10,
                      ),
              }.toList()..sort((a, b) => b.compareTo(a));
              for (final lines in [null, 3, 2, 1]) {
                // Prefer an intact compact passage in any safe pocket before
                // accepting a narrower progressive reading window.
                for (final masks in [critical, faces]) {
                  for (final width in widths) {
                    final compact = ComicLensMetrics.measure(
                      text: target.text,
                      speaker: target.speaker,
                      style: compactStyle,
                      scaler: scaler,
                      viewport: Size(
                        width,
                        lines == null
                            ? readingViewport.height
                            : scaler.scale(20) * 1.4 * lines + 26,
                      ),
                      direction: Directionality.of(context),
                      compact: true,
                    );
                    final nearby = locate(masks, metrics: compact);
                    if (nearby == null) continue;
                    measure = compact;
                    _metrics = compact;
                    _measuredStyle = compactStyle;
                    style = compactStyle;
                    _placement = nearby;
                    break;
                  }
                  if (_placement != null) break;
                }
                if (_placement != null) break;
              }
            }
            _placement ??= locate(faces, allowOverlap: true, metrics: measure);
            _unavoidableArtworkOverlap =
                _placement != null &&
                critical.any((r) => r.inflate(3).overlaps(_placement!));
            _artworkFallback =
                _placement != null &&
                avoid.any((r) => r.inflate(3).overlaps(_placement!));
            // Text and size change together. Animate position only when its
            // whole travel envelope remains inside the safe viewing bounds.
            final travel = oldPlacement == null || _placement == null
                ? null
                : (oldPlacement.topLeft & measure!.size).expandToInclude(
                    _placement!,
                  );
            _animatePlacement =
                travel != null &&
                viewing.deflate(8).contains(travel.topLeft) &&
                viewing.deflate(8).contains(travel.bottomRight) &&
                (oldPlacement!.center - _placement!.center).distance <= 64 &&
                ![
                  handle,
                  ...critical.map((r) => r.inflate(3)),
                ].any((r) => travel.overlaps(r));
            _placementTargetId = target.id;
            _placementDirty = false;
          }
          if (target != null && measure != null && _placement != null) {
            _renderedReadProgress = _readProgress;
            _lastLens = AnimatedPositioned(
              key: const ValueKey('comic_lens_position'),
              duration: Duration(
                milliseconds: _reduced || !_animatePlacement ? 0 : 160,
              ),
              curve: Curves.easeOutCubic,
              left: _placement!.left,
              top: _placement!.top,
              child: IgnorePointer(
                child: FadeTransition(
                  opacity: _fade,
                  child: SizedBox.fromSize(
                    size: measure.size,
                    child: ComicLiquidLens(
                      key: const ValueKey('comic_liquid_lens'),
                      target: target,
                      metrics: measure,
                      style: style,
                      scaler: scaler,
                      dark: dark,
                      overArtwork: panels.any(
                        (p) => _rect(p).overlaps(_placement!),
                      ),
                      artworkFallback: _artworkFallback,
                      unavoidableArtworkOverlap: _unavoidableArtworkOverlap,
                      reducedMotion: _reduced,
                      readingProgress: _readProgress,
                      dragPosition: _finger!,
                      direction: target.bounds.center - _placement!.center,
                    ),
                  ),
                ),
              ),
            );
          }
          final reading = _resetQueued ? null : _readingTarget;
          final stage = Stack(
            key: _stageKey,
            clipBehavior: Clip.hardEdge,
            children: [
              RepaintBoundary(child: widget.child),
              // The top hit-test surface consumes secondary pointers during a drag.
              // The original pointer stays routed to the handle's Listener.
              if (_active)
                Positioned.fill(
                  child: Listener(
                    onPointerDown: (_) => _quickTap = false,
                    child: const ModalBarrier(
                      dismissible: false,
                      color: Colors.transparent,
                    ),
                  ),
                ),
              if (target != null && measure != null && _placement != null) ...[
                Positioned.fromRect(
                  rect: target.bounds.inflate(3),
                  child: IgnorePointer(
                    child: DecoratedBox(
                      key: const ValueKey('comic_magnifier_selection'),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: .62),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              ?_lastLens,
              Positioned(
                key: const ValueKey('comic_magnifier_handle_position'),
                left: 0,
                top: 0,
                child: AnimatedBuilder(
                  animation: _handleChanges,
                  builder: (context, child) {
                    final position = _handle(size);
                    return Transform.translate(offset: position, child: child!);
                  },
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    onTap: widget.onToggleArtworkZoom == null ? null : _tap,
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _start,
                      onPointerMove: (e) {
                        if (e.pointer == _pointer) _move(e.position);
                      },
                      onPointerUp: (e) {
                        if (e.pointer == _pointer) _finish();
                      },
                      onPointerCancel: (e) {
                        if (e.pointer == _pointer) _finish(cancelled: true);
                      },
                      child: Semantics(
                        key: const ValueKey('comic_magnifier_button'),
                        label: hint,
                        button: true,
                        toggled: widget.onToggleArtworkZoom == null
                            ? null
                            : widget.artworkZoomEnabled,
                        onTap: widget.onToggleArtworkZoom == null
                            ? null
                            : _toggleArtworkZoom,
                        // Comic overlays retain their own screen-reader text semantics.
                        child: Tooltip(
                          message: hint,
                          triggerMode: TooltipTriggerMode.manual,
                          child: SizedBox.square(
                            dimension: handleSize,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // Explicit oversized paint bounds: neither the
                                // pulse nor the ring relies on cache overflow of
                                // the 48 dp hitbox. Only the screen clips it.
                                Positioned(
                                  left: -16,
                                  top: -16,
                                  width: 80,
                                  height: 80,
                                  child: IgnorePointer(
                                    child: RepaintBoundary(
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          AnimatedBuilder(
                                            animation: _recognition,
                                            builder: (context, child) {
                                              final ms =
                                                  _recognition.value * 450;
                                              final pulse = ms < 100
                                                  ? Curves.easeOutCubic
                                                        .transform(ms / 100)
                                                  : 1 -
                                                        Curves.easeOutCubic
                                                            .transform(
                                                              ((ms - 100) / 180)
                                                                  .clamp(
                                                                    0.0,
                                                                    1.0,
                                                                  ),
                                                            );
                                              return Transform.scale(
                                                key: const ValueKey(
                                                  'comic_magnifier_recognition_scale',
                                                ),
                                                scale: 1 + .12 * pulse,
                                                transformHitTests: false,
                                                child: _FloatingComicHandle(
                                                  active: _active,
                                                  dark: dark,
                                                  size: 44,
                                                  highlight: pulse,
                                                  state: iconState,
                                                  reduced: _reduced,
                                                ),
                                              );
                                            },
                                          ),
                                          // Foreground ring remains distinguishable
                                          // from the enlarged glass circumference.
                                          FadeTransition(
                                            key: const ValueKey(
                                              'comic_magnifier_ripple',
                                            ),
                                            opacity: _rippleOpacity,
                                            child: AnimatedBuilder(
                                              animation: _rippleRadius,
                                              builder: (context, child) =>
                                                  CustomPaint(
                                                    size: const Size.square(80),
                                                    painter:
                                                        _RecognitionRingPainter(
                                                          _rippleRadius.value,
                                                        ),
                                                  ),
                                            ),
                                          ),
                                        ],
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
              if (reading != null && viewing.width > 48 && viewing.height > 80)
                _readingCard(reading, viewing, size, locale),
            ],
          );
          return PopScope(
            canPop: !_readingOpen && !_active,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && _readingOpen) _dismissReading();
              if (!didPop && _active) _finish(cancelled: true);
            },
            child: CallbackShortcuts(
              bindings: {
                if (_active || _readingOpen)
                  const SingleActivator(LogicalKeyboardKey.escape): () {
                    _dismissReading();
                    if (_active) _finish(cancelled: true);
                  },
              },
              child: stage,
            ),
          );
        },
      ),
    );
  }

  Widget _readingCard(
    ComicTextTarget target,
    Rect viewing,
    Size stage,
    Locale locale,
  ) {
    const gutter = 12.0;
    final width = math.min(440.0, viewing.width - gutter * 2);
    final above = target.bounds.center.dy > viewing.center.dy;
    final height = (viewing.height * .47).clamp(52.0, 310.0);
    final x = (target.bounds.center.dx - width / 2).clamp(
      viewing.left + gutter,
      viewing.right - gutter - width,
    );
    final anchor = above
        ? (target.bounds.top - 8).clamp(
            viewing.top + height + gutter,
            viewing.bottom - gutter,
          )
        : (target.bounds.bottom + 8).clamp(
            viewing.top + gutter,
            viewing.bottom - height - gutter,
          );
    final colors = Theme.of(context).colorScheme;
    final heading = target.speaker.isNotEmpty
        ? target.speaker
        : (target.kind == ComicTextKind.caption
                  ? 'comic_read_narration'
                  : 'comic_read_dialogue')
              .tr;
    return Positioned(
      left: x,
      width: width,
      top: above ? null : anchor,
      bottom: above ? stage.height - anchor : null,
      child: IgnorePointer(
        ignoring: !_readingOpen,
        child: ExcludeSemantics(
          excluding: !_readingOpen,
          child: TapRegion(
            groupId: _registry,
            onTapOutside: (event) {
              if (viewing.contains(_stage.globalToLocal(event.position))) {
                _dismissReading();
              }
            },
            child: FadeTransition(
              opacity: _readingOpacity,
              child: ScaleTransition(
                scale: _readingScale,
                alignment: above ? Alignment.bottomCenter : Alignment.topCenter,
                child: Material(
                  key: const ValueKey('comic_reading_passage'),
                  elevation: 5,
                  color: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                    side: BorderSide(
                      color: AppColors.gold.withValues(alpha: .65),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: height),
                    child: Stack(
                      alignment: Alignment.topRight,
                      children: [
                        Scrollbar(
                          controller: _readingScroll,
                          thumbVisibility: true,
                          thickness: 4,
                          radius: const Radius.circular(4),
                          child: SingleChildScrollView(
                            key: ValueKey(target.id),
                            controller: _readingScroll,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                            primary: false,
                            child: MergeSemantics(
                              child: Semantics(
                                liveRegion: true,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 40),
                                      child: Text(
                                        heading,
                                        style: AppFonts.body(
                                          locale,
                                          base: TextStyle(
                                            color: colors.onSurface,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      target.text,
                                      style: AppFonts.body(
                                        locale,
                                        base: TextStyle(
                                          color: colors.onSurface,
                                          fontSize: 21,
                                          height: 1.4,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('comic_reading_close'),
                          tooltip: 'close'.tr,
                          onPressed: _dismissReading,
                          icon: const Icon(Icons.close_rounded),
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
    );
  }
}

// Radius animates in paint coordinates so the ring retains a crisp 1.8 dp
// stroke as it expands. Its 80 dp layer includes the entire soft halo.
class _RecognitionRingPainter extends CustomPainter {
  const _RecognitionRingPainter(this.radius);
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.gold.withValues(alpha: .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = AppColors.gold,
    );
  }

  @override
  bool shouldRepaint(_RecognitionRingPainter oldDelegate) =>
      radius != oldDelegate.radius;
}

class _FloatingComicHandle extends StatelessWidget {
  static final _blur = ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3);
  const _FloatingComicHandle({
    required this.active,
    required this.dark,
    required this.size,
    this.highlight = 0,
    required this.state,
    required this.reduced,
  });
  final ComicMagnifierIconState state;
  final bool reduced;
  final double highlight;
  final bool active, dark;
  final double size;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const ValueKey('comic_magnifier_visible_handle'),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .09),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: ClipOval(
      child: BackdropFilter(
        filter: _blur,
        // A moving backdrop filter forces a new scene readback every frame.
        // Retain the same transparent glass/reflection while dragging; restore
        // its stationary frosted backdrop once docked.
        enabled: !active,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (dark ? const Color(0xFF26313B) : Colors.white).withValues(
              alpha: active ? .24 : .38,
            ),
            border: Border.all(
              color: Color.lerp(
                state == ComicMagnifierIconState.artworkZoom
                    ? AppColors.gold
                    : Colors.white.withValues(alpha: active ? .7 : .46),
                const Color(0xFFFFD77A),
                highlight,
              )!,
              width: state == ComicMagnifierIconState.artworkZoom
                  ? 1.4
                  : .8 + highlight * .6,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: .22),
                Colors.white.withValues(alpha: .025),
              ],
            ),
          ),
          child: RepaintBoundary(
            key: const ValueKey('comic_magnifier_icon_surface'),
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: reduced ? 0 : 180),
              child: Icon(
                switch (state) {
                  ComicMagnifierIconState.idle => Icons.zoom_in_rounded,
                  ComicMagnifierIconState.textReading =>
                    Icons.document_scanner_outlined,
                  ComicMagnifierIconState.artworkZoom =>
                    Icons.zoom_out_map_rounded,
                },
                key: ValueKey('comic_magnifier_icon_${state.name}'),
                size: state == ComicMagnifierIconState.textReading ? 25 : 23,
                color: Color.lerp(
                  AppColors.gold,
                  const Color(0xFFFFD77A),
                  highlight,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

@immutable
class ComicLensMetrics {
  const ComicLensMetrics(
    this.size,
    this.textHeight,
    this.speakerHeight, [
    this.lineHeight = 27,
    this.inlineSpeaker = false,
    this.speakerWidth = 0,
    this.compact = false,
  ]);
  final Size size;
  final double textHeight, speakerHeight, lineHeight;
  final bool inlineSpeaker, compact;
  final double speakerWidth;
  EdgeInsets get padding => compact
      ? const EdgeInsets.symmetric(horizontal: 13, vertical: 5)
      : inlineSpeaker
      ? const EdgeInsets.symmetric(horizontal: 18, vertical: 6)
      : const EdgeInsets.symmetric(horizontal: 30, vertical: 16);
  double get overflow =>
      math.max(0, textHeight + speakerHeight + padding.vertical - size.height);

  static ComicLensMetrics measure({
    required String text,
    required String speaker,
    required TextStyle style,
    required TextScaler scaler,
    required Size viewport,
    required TextDirection direction,
    bool compact = false,
  }) {
    final maxWidth = math.max(80.0, math.min(386.0, viewport.width - 16));
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth - 60);
    final label = TextPainter(
      text: TextSpan(
        text: speaker,
        style: style.copyWith(
          fontSize: 12,
          height: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth - 60);
    final inline =
        speaker.isNotEmpty &&
        (compact ||
            (!text.contains('\n') &&
                painter.maxIntrinsicWidth + label.maxIntrinsicWidth + 46 <=
                    maxWidth));
    final labelWidth = !inline
        ? 0.0
        : compact
        ? math.min(label.maxIntrinsicWidth.ceilToDouble(), (maxWidth - 34) * .4)
        : label.maxIntrinsicWidth.ceilToDouble();
    final horizontalPadding = compact
        ? 26.0
        : inline
        ? 36.0
        : 60.0;
    final verticalPadding = compact
        ? 10.0
        : inline
        ? 12.0
        : 32.0;
    final naturalWidth = inline
        ? painter.maxIntrinsicWidth + labelWidth + 8
        : math.max(painter.maxIntrinsicWidth, label.maxIntrinsicWidth);
    final width = (naturalWidth.ceilToDouble() + horizontalPadding + 2)
        .clamp(math.min(148.0, maxWidth), maxWidth)
        .toDouble();
    painter.layout(
      maxWidth: width - horizontalPadding - (inline ? labelWidth + 8 : 0),
    );
    label.layout(maxWidth: inline ? labelWidth : width - horizontalPadding);
    final labelHeight = speaker.isEmpty || inline ? 0.0 : label.height + 6;
    var height = painter.height;
    final lineHeight =
        painter.computeLineMetrics().firstOrNull?.height ??
        painter.preferredLineHeight;
    if (compact && inline) {
      height = math.max(
        height,
        label.height + math.max(0, (lineHeight - scaler.scale(12) * 1.4) / 2),
      );
    }
    painter.dispose();
    label.dispose();
    return ComicLensMetrics(
      Size(
        width,
        math.min(
          height + labelHeight + verticalPadding,
          math.max(
            compact ? lineHeight + verticalPadding : 44,
            viewport.height - 16,
          ),
        ),
      ),
      height,
      labelHeight,
      lineHeight,
      inline,
      labelWidth,
      compact,
    );
  }
}

/// Live blurred glass; Impeller additionally refracts its rim. Typical comic
/// passages are shown in full, without a fixed-height or two-line reading lane.
class ComicLiquidLens extends StatefulWidget {
  const ComicLiquidLens({
    super.key,
    required this.target,
    required this.metrics,
    required this.style,
    required this.scaler,
    required this.dark,
    required this.direction,
    required this.reducedMotion,
    this.dragPosition = Offset.zero,
    this.readingProgress = 0,
    this.overArtwork = true,
    this.artworkFallback = false,
    this.unavoidableArtworkOverlap = false,
  });
  final ComicTextTarget target;
  final ComicLensMetrics metrics;
  final TextStyle style;
  final TextScaler scaler;
  final bool dark, reducedMotion;
  final bool overArtwork;
  final bool artworkFallback;
  final bool unavoidableArtworkOverlap;
  final double readingProgress;
  final Offset direction;
  final Offset dragPosition;
  @override
  State<ComicLiquidLens> createState() => _ComicLiquidLensState();
}

class _ComicLiquidLensState extends State<ComicLiquidLens>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _program;
  static final _blur = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5);
  ui.FragmentShader? _shader;
  late final AnimationController _settle;
  Offset _impulse = Offset.zero;
  @override
  void initState() {
    super.initState();
    _settle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 230),
      value: 1,
    );
    if (ui.ImageFilter.isShaderFilterSupported) _loadShader();
  }

  @override
  void didUpdateWidget(ComicLiquidLens oldWidget) {
    super.didUpdateWidget(oldWidget);
    final delta = widget.dragPosition - oldWidget.dragPosition;
    if (widget.reducedMotion) {
      _impulse = Offset.zero;
      _settle.stop();
    } else if (delta.distanceSquared > .01) {
      final impulse = delta / 10 + _impulse * (1 - _settle.value) * .25;
      _impulse = impulse.distance > 2.2
          ? impulse / impulse.distance * 2.2
          : impulse;
      _settle.forward(from: 0);
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await (_program ??= ui.FragmentProgram.fromAsset(
        'shaders/comic_liquid_lens.frag',
      ));
      if (mounted) setState(() => _shader = program.fragmentShader());
    } catch (_) {
      // Clear glass remains available on a device with a shader load failure.
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final shape = _DropClipper(
      w.direction,
      _impulse,
      _settle,
      compact: w.metrics.compact,
    );
    Widget glass = CustomPaint(
      painter: _GlassPainter(
        w.dark,
        w.overArtwork,
        w.direction,
        _impulse,
        _settle,
        compact: w.metrics.compact,
      ),
      child: const SizedBox.expand(),
    );
    glass = BackdropFilter(
      filter: _shader != null && ui.ImageFilter.isShaderFilterSupported
          ? ui.ImageFilter.compose(
              outer: ui.ImageFilter.shader(_shader!),
              inner: _blur,
            )
          : _blur,
      child: glass,
    );
    final label = _contrastText(
      w.target.speaker,
      const ValueKey('comic_lens_speaker'),
      w.style.copyWith(
        fontSize: 12,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: const Color(0xFFFAFCFF).withValues(alpha: .82),
      ),
    );
    final body = _contrastText(
      w.target.text,
      const ValueKey('comic_lens_text'),
      w.style,
    );
    final passage = w.metrics.inlineSpeaker
        ? Row(
            crossAxisAlignment: w.metrics.compact
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: w.metrics.compact
                      ? math.max(
                          0,
                          (w.metrics.lineHeight - w.scaler.scale(12) * 1.4) / 2,
                        )
                      : 0,
                ),
                child: SizedBox(width: w.metrics.speakerWidth, child: label),
              ),
              const SizedBox(width: 8),
              Expanded(child: body),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (w.target.speaker.isNotEmpty) ...[
                label,
                const SizedBox(height: 6),
              ],
              body,
            ],
          );
    // Only pathological passages larger than the entire available viewport
    // need a reading viewport. Ordinary captions never lose lines to a crop.
    final content = w.metrics.overflow <= .1
        ? passage
        : ClipRect(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: _ReadingWindow(
                key: ValueKey(w.target.id),
                overflow: w.metrics.overflow,
                reduced: w.reducedMotion,
                manualProgress: w.readingProgress,
                child: passage,
              ),
            ),
          );
    return TweenAnimationBuilder<double>(
      key: ValueKey(w.target.id),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: w.reducedMotion ? 0 : 180),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: .96 + value * .04, child: child),
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: '${w.target.speaker} ${w.target.text}'.trim(),
        excludeSemantics: true,
        child: ClipPath(
          clipper: shape,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: glass),
              Padding(
                padding: w.metrics.padding,
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: w.reducedMotion ? 0 : 100),
                  // Only one text is ever painted; the old selection is removed
                  // immediately, avoiding stacked, unreadable crossfades.
                  layoutBuilder: (current, previous) =>
                      current ?? const SizedBox.shrink(),
                  child: SizedBox(
                    key: ValueKey(w.target.id),
                    width: double.infinity,
                    child: content,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contrastText(String text, Key key, TextStyle style) => Text(
    text,
    key: key,
    textScaler: widget.scaler,
    // Keep contrast local to glyphs instead of darkening the whole illustration.
    // Pale margins need a crisper shadow; artwork uses a softer one. No stroke.
    style: style.copyWith(
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: widget.overArtwork ? .78 : .86),
          blurRadius: widget.overArtwork ? 1.8 : 1.3,
          offset: const Offset(0, .8),
        ),
      ],
    ),
    softWrap: true,
  );
}

/// Long accessibility-scaled passages keep their type size. Holding still
/// scrolls them once, with a reading pause at both ends; no flashing marquee.
class _ReadingWindow extends StatefulWidget {
  const _ReadingWindow({
    super.key,
    required this.overflow,
    required this.reduced,
    required this.manualProgress,
    required this.child,
  });
  final double overflow;
  final bool reduced;
  final double manualProgress;
  final Widget child;
  @override
  State<_ReadingWindow> createState() => _ReadingWindowState();
}

class _ReadingWindowState extends State<_ReadingWindow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 4000 + (widget.overflow * 110).round()),
    );
    if (widget.overflow > 0 && !widget.reduced) _motion.forward();
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _motion,
    child: widget.child,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        0,
        -widget.overflow *
            (widget.manualProgress > 0
                ? widget.manualProgress
                : const Interval(.25, .9).transform(_motion.value)),
      ),
      child: child,
    ),
  );
}

// One continuous spline: a domed crown, gently narrower lower body and a
// directional capillary tip. No rounded rectangle or boolean path union.
Path _dropPath(
  Size size,
  Offset direction,
  Offset drift, {
  bool compact = false,
}) {
  const count = 48;
  final angle = math.atan2(direction.dy, direction.dx);
  final points = <Offset>[];
  Offset inside(Offset p) =>
      Offset(p.dx.clamp(1.0, size.width - 1), p.dy.clamp(1.0, size.height - 1));
  for (var i = 0; i < count; i++) {
    final t = i * math.pi * 2 / count;
    final c = math.cos(t), s = math.sin(t);
    double soft(double v, double power) =>
        v.sign * math.pow(v.abs(), power).toDouble();
    final x = soft(c, .25), y = soft(s, .25);
    final delta = math.atan2(math.sin(t - angle), math.cos(t - angle));
    final tip = 9 * math.exp(-delta * delta / .025);
    final taper = 1 - .04 * math.max(0, y);
    points.add(
      inside(
        Offset(
          size.width / 2 +
              x * (size.width / 2 - 10) * taper +
              math.cos(angle) * tip +
              drift.dx * (1 - y * y),
          size.height / 2 +
              // The new compact reading window has 5 dp text padding. Its
              // shallower crown keeps that entire reading line inside the clip.
              y * (size.height / 2 - (compact ? 3 : 6)) +
              math.sin(angle) * tip +
              drift.dy * (1 - x * x) +
              x * 1.5,
        ),
      ),
    );
  }
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  // Catmull–Rom to cubic Bezier keeps both the rim and clip tangent-continuous.
  for (var i = 0; i < count; i++) {
    final a = points[(i + count - 1) % count];
    final b = points[i], c = points[(i + 1) % count];
    final d = points[(i + 2) % count];
    final p = inside(b + (c - a) / 6), q = inside(c - (d - b) / 6);
    path.cubicTo(p.dx, p.dy, q.dx, q.dy, c.dx, c.dy);
  }
  return path..close();
}

Offset _settledDrift(Offset impulse, Animation<double> settle) =>
    impulse * (1 - Curves.easeOutCubic.transform(settle.value));

class _DropClipper extends CustomClipper<Path> {
  _DropClipper(
    this.direction,
    this.impulse,
    this.settle, {
    this.compact = false,
  }) : super(reclip: settle);
  final bool compact;
  final Offset direction, impulse;
  final Animation<double> settle;
  @override
  Path getClip(Size size) => _dropPath(
    size,
    direction,
    _settledDrift(impulse, settle),
    compact: compact,
  );
  @override
  bool shouldReclip(_DropClipper oldClipper) =>
      oldClipper.direction != direction ||
      oldClipper.impulse != impulse ||
      oldClipper.compact != compact;
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(
    this.dark,
    this.overArtwork,
    this.direction,
    this.impulse,
    this.settle, {
    this.compact = false,
  }) : super(repaint: settle);
  final bool dark, overArtwork, compact;
  final Offset direction, impulse;
  final Animation<double> settle;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final drift = _settledDrift(impulse, settle);
    final path = _dropPath(size, direction, drift, compact: compact);
    // Clear neutral glass: most of the original artwork's light is retained.
    // Contrast protection belongs to the glyphs, not an opaque coloured plate.
    final tint = overArtwork ? (dark ? .12 : .14) : (dark ? .16 : .18);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF30383F).withValues(alpha: tint),
            const Color(0xFF202830).withValues(alpha: tint + .02),
            const Color(0xFF485058).withValues(alpha: tint - .02),
          ],
        ).createShader(rect),
    );
    // A quiet inner reflection follows the contour, without a glowing halo.
    canvas.save();
    canvas.translate(size.width * .009, size.height * .025);
    canvas.scale(.982, .95);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .19),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: .025),
          ],
          stops: const [0, .36, 1],
        ).createShader(rect),
    );
    canvas.restore();
    // A sub-pixel neutral edge gives the clear rim definition on pale margins.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = (dark ? Colors.white : const Color(0xFF5E503B)).withValues(
          alpha: .10,
        ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .75
        ..shader = LinearGradient(
          begin: Alignment(-.85 + drift.dx * .06, -1),
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .92),
            Colors.white.withValues(alpha: .2),
            const Color(0xFFCFDDEB).withValues(alpha: .28),
            Colors.white.withValues(alpha: .7),
          ],
          stops: const [0, .32, .65, 1],
        ).createShader(rect),
    );
    // Short edge glints, clipped to the glass; no long decorative stripe.
    final glint = Path()
      ..moveTo(size.width * .09, size.height * .22)
      ..quadraticBezierTo(
        size.width * .13,
        size.height * .08,
        size.width * .32,
        size.height * .075,
      );
    canvas.drawPath(
      glint,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: .72),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) =>
      oldDelegate.dark != dark ||
      oldDelegate.overArtwork != overArtwork ||
      oldDelegate.direction != direction ||
      oldDelegate.impulse != impulse ||
      oldDelegate.compact != compact;
}
