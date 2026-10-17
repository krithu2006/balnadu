import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';

import '../models/comic_page.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'comic_magnifier_artwork_zones.dart';

enum ComicTextKind { caption, dialogue }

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
  Rect clamp(Offset p) => Rect.fromLTWH(
    p.dx.clamp(safe.left, math.max(safe.left, safe.right - size.width)),
    p.dy.clamp(safe.top, math.max(safe.top, safe.bottom - size.height)),
    size.width,
    size.height,
  );
  final candidates = <Rect>[
    clamp(
      Offset(target.center.dx - size.width / 2, target.top - size.height - 12),
    ),
    clamp(Offset(target.left, target.top - size.height - 12)),
    clamp(Offset(target.right - size.width, target.top - size.height - 12)),
    clamp(Offset(target.right + 12, target.center.dy - size.height / 2)),
    clamp(
      Offset(target.left - size.width - 12, target.center.dy - size.height / 2),
    ),
    clamp(Offset(finger.dx - size.width / 2, finger.dy - size.height - 46)),
    clamp(Offset(finger.dx + 44, finger.dy - size.height / 2)),
    clamp(Offset(finger.dx - size.width - 60, finger.dy - size.height / 2)),
    clamp(Offset(finger.dx - size.width / 2, finger.dy + 46)),
    for (final pocket in safePockets)
      if (pocket.width >= size.width && pocket.height >= size.height)
        clamp(pocket.center - Offset(size.width / 2, size.height / 2)),
    // Use existing margins and gaps without changing page composition.
    for (final y in [safe.top, safe.bottom - size.height])
      for (final x in [safe.left, safe.right - size.width]) clamp(Offset(x, y)),
    for (final panel in artwork)
      for (final y in [
        panel.top - size.height - 6,
        panel.top + 8,
        panel.bottom - size.height - 8,
        panel.bottom + 6,
      ])
        for (final x in [
          safe.left,
          target.center.dx - size.width / 2,
          safe.right - size.width,
        ])
          clamp(Offset(x, y)),
    // Sample nearby edges as well as corners, so an authored protected region
    // cannot force a lens into the controls or to the opposite end of the page.
    for (double y = safe.top; y <= safe.bottom - size.height; y += 32)
      for (double x = safe.left; x <= safe.right - size.width; x += 40)
        clamp(Offset(x, y)),
    for (final region in [...protected, ...excluded])
      for (final y in [region.top - size.height - 4, region.bottom + 4])
        for (double x = safe.left; x <= safe.right - size.width; x += 20)
          clamp(Offset(x, y)),
    if (previous != null) clamp(previous.topLeft),
  ];
  double score(Rect rect) {
    var value = _distance(target.center, rect) * 5;
    value += (rect.center.dx - target.center.dx).abs() * .2;
    // Above first, provided the artwork and control exclusions allow it.
    if (rect.bottom > target.top - 4) {
      value += rect.center.dy < target.center.dy ? 65 : 140;
    }
    value += _area(rect.intersect(target.inflate(4))) * 6;
    for (final text in textBounds) {
      value += _area(rect.intersect(text.inflate(2))) * .8;
    }
    value +=
        _area(rect.intersect(Rect.fromCircle(center: finger, radius: 24))) * 4;
    for (final pocket in safePockets) {
      value -= _area(rect.intersect(pocket)) * .4;
    }
    for (final mask in protected) {
      value += _area(rect.intersect(mask.inflate(3))) * 24;
    }
    for (final panel in artwork) {
      value += _area(rect.intersect(panel)) * .015;
    }
    if (previous != null) {
      value += math.min(60, (rect.center - previous.center).distance * .18);
    }
    return value;
  }

  Rect? best;
  var bestScore = double.infinity;
  for (final r in candidates) {
    if (r.left >= safe.left &&
        r.top >= safe.top &&
        r.right <= safe.right &&
        r.bottom <= safe.bottom &&
        (allowArtworkOverlap ||
            !protected.any((e) => e.inflate(3).overlaps(r))) &&
        !excluded.any((e) => e.overlaps(r))) {
      // Score each candidate once. Keep the original first-wins tie order.
      final value = score(r);
      if (value < bestScore) {
        best = r;
        bestScore = value;
      }
    }
  }
  return best;
}

class _Registry {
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
  const _Scope({required this.registry, required super.child});
  final _Registry registry;
  static _Scope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scope>();
  @override
  bool updateShouldNotify(_Scope oldWidget) => oldWidget.registry != registry;
}

/// Wrap the painted box itself, inside its existing layout constraints.
class ComicMagnifierTarget extends SingleChildRenderObjectWidget {
  const ComicMagnifierTarget({
    super.key,
    required this.pageId,
    required this.id,
    required this.text,
    required this.kind,
    this.speaker = '',
    required super.child,
  });
  final String pageId, text, speaker;
  final Object id;
  final ComicTextKind kind;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _TargetBox(_Scope.of(context)?.registry, this);
  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    (renderObject as _TargetBox).update(_Scope.of(context)?.registry, this);
  }
}

class _TargetBox extends RenderProxyBox {
  _TargetBox(this.registry, this.data);
  _Registry? registry;
  ComicMagnifierTarget data;
  void update(_Registry? next, ComicMagnifierTarget value) {
    registry?.targets.remove(this);
    registry = next;
    data = value;
    if (attached) registry?.targets.add(this);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    registry?.targets.add(this);
  }

  @override
  void detach() {
    registry?.targets.remove(this);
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
    this.locale,
    required this.child,
  });
  final String pageId;
  final Locale? locale;
  final ValueChanged<bool> onActiveChanged;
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
  late final Animation<double> _rippleScale;
  Object? _recognizedId;
  int? _selectionFrame;
  late final AnimationController _fade;
  Widget? _lastLens;
  Object? _placementTargetId;
  bool _artworkFallback = false;
  bool _unavoidableArtworkOverlap = false;
  bool _dockPending = false;
  late ComicMagnifierDock _dock;
  Rect? _dockBounds;
  bool _boundsQueued = false;
  bool _dragged = false;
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
      duration: const Duration(milliseconds: 300),
      value: 1,
    );
    _rippleOpacity = Tween<double>(begin: .32, end: 0).animate(_recognition);
    _rippleScale = Tween<double>(begin: 1, end: 1.28).animate(_recognition);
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
  }

  @override
  void didUpdateWidget(ComicTextMagnifier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageId != widget.pageId ||
        oldWidget.locale != widget.locale) {
      _queueReset();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = widget.locale ?? Localizations.localeOf(context);
    final scaler = MediaQuery.textScalerOf(context);
    final brightness = Theme.of(context).brightness;
    if (_lastLocale != null &&
        (_lastLocale != locale ||
            _lastScaler != scaler ||
            _lastBrightness != brightness ||
            !TickerMode.valuesOf(context).enabled)) {
      _queueReset();
    }
    _lastLocale = locale;
    _lastScaler = scaler;
    _lastBrightness = brightness;
  }

  void _queueReset() {
    if (_resetQueued || (!_active && _lastLens == null)) return;
    _resetQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resetQueued = false;
      if (mounted) _finish(cancelled: true);
    });
  }

  @override
  void didChangeMetrics() => _finish(cancelled: true);
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _finish(cancelled: true);
  }

  @override
  void dispose() {
    _pointer = null;
    _finger = null;
    WidgetsBinding.instance.removeObserver(this);
    _dockAnimation.dispose();
    _handleMotion.dispose();
    _recognition.dispose();
    _cancelSelectionFrame();
    _fade.dispose();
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
  List<ComicTextTarget> _targets() => [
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

  void _start(PointerDownEvent event) {
    if (_active) return;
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
    _dragged = _dragged || (point - _down).distance >= 8;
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
    _cancelSelectionFrame();
    _recognition.stop();
    _recognition.value = 1;
    _recognizedId = null;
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final locale = widget.locale ?? Localizations.localeOf(context);
    final hint = switch (locale.languageCode) {
      'kn' => 'ದೊಡ್ಡದಾಗಿ ಓದಲು ಕಾಮಿಕ್ ಪಠ್ಯದ ಕಡೆಗೆ ಎಳೆಯಿರಿ',
      'hi' => 'बड़ा पढ़ने के लिए कॉमिक के पाठ की ओर खींचें',
      _ => 'Drag toward comic text to read it larger',
    };
    return _Scope(
      registry: _registry,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _refreshDockBounds();
          if (_lastSize != null && _lastSize != size) _queueReset();
          _lastSize = size;
          final target = _resetQueued
              ? null
              : _targets().where((t) => t.id == _selected?.id).firstOrNull;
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
              artwork: [for (final p in panels) _rect(p)],
              textBounds: [for (final t in targets) t.bounds],
              protected: masks,
              allowArtworkOverlap: allowOverlap,
              safePockets: [
                for (final p in panels)
                  for (final z in p.data.panel.magnifierSafeZones) zone(p, z),
              ],
            );
            _placement = locate(avoid);
            _artworkFallback = false;
            _unavoidableArtworkOverlap = false;
            // Full-character masks can leave no nearby empty space. Preserve
            // reviewed faces/gestures first; never manufacture a reading lane.
            if (_placement == null ||
                _distance(target.bounds.center, _placement!) > 110) {
              final nearby = locate(critical);
              if (nearby != null &&
                  (_placement == null ||
                      _distance(target.bounds.center, nearby) + 36 <
                          _distance(target.bounds.center, _placement!))) {
                _placement = nearby;
                _artworkFallback = true;
              }
            }
            // Use the measured 20 px alternative when 21 px loses an actual
            // nearby artwork-safe gap. Never trade safe geometry for type size.
            if (style.fontSize == 21 &&
                (_placement == null ||
                    _distance(target.bounds.center, _placement!) > 110)) {
              final compactStyle = style.copyWith(fontSize: 20);
              final compactMetrics = ComicLensMetrics.measure(
                text: target.text,
                speaker: target.speaker,
                style: compactStyle,
                scaler: scaler,
                viewport: readingViewport,
                direction: Directionality.of(context),
              );
              var compact = locate(avoid, metrics: compactMetrics);
              var compactFallback = false;
              if (compact == null ||
                  _distance(target.bounds.center, compact) > 110) {
                final nearby = locate(critical, metrics: compactMetrics);
                if (nearby != null &&
                    (compact == null ||
                        _distance(target.bounds.center, nearby) + 36 <
                            _distance(target.bounds.center, compact))) {
                  compact = nearby;
                  compactFallback = true;
                }
              }
              if (compact != null &&
                  (_placement == null ||
                      _distance(target.bounds.center, compact) + 36 <
                          _distance(target.bounds.center, _placement!))) {
                measure = compactMetrics;
                _metrics = compactMetrics;
                _measuredStyle = compactStyle;
                style = compactStyle;
                _placement = compact;
                _artworkFallback = compactFallback;
              }
            }
            if (_placement == null) {
              _placement = locate(critical, allowOverlap: true);
              _artworkFallback = true;
              _unavoidableArtworkOverlap = true;
            }
            // Text and size change together. Animate position only when its
            // whole travel envelope remains inside the safe viewing bounds.
            final travel = oldPlacement == null || _placement == null
                ? null
                : (oldPlacement.topLeft & measure.size).expandToInclude(
                    _placement!,
                  );
            _animatePlacement =
                travel != null &&
                viewing.deflate(8).contains(travel.topLeft) &&
                viewing.deflate(8).contains(travel.bottomRight) &&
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
          return Stack(
            key: _stageKey,
            clipBehavior: Clip.hardEdge,
            children: [
              RepaintBoundary(child: widget.child),
              // The top hit-test surface consumes secondary pointers during a drag.
              // The original pointer stays routed to the handle's Listener.
              if (_active)
                const Positioned.fill(
                  child: ModalBarrier(
                    dismissible: false,
                    color: Colors.transparent,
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
                left: 0,
                top: 0,
                child: AnimatedBuilder(
                  animation: _handleChanges,
                  builder: (context, child) {
                    final position = _handle(size);
                    return Transform.translate(offset: position, child: child!);
                  },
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
                      // Comic overlays retain their own screen-reader text semantics.
                      child: Tooltip(
                        message: hint,
                        triggerMode: TooltipTriggerMode.manual,
                        child: RepaintBoundary(
                          child: SizedBox.square(
                            dimension: handleSize,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: FadeTransition(
                                      key: const ValueKey(
                                        'comic_magnifier_ripple',
                                      ),
                                      opacity: _rippleOpacity,
                                      child: ScaleTransition(
                                        scale: _rippleScale,
                                        child: Padding(
                                          padding: const EdgeInsets.all(2),
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.gold,
                                                width: .8,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: AnimatedBuilder(
                                    animation: _recognition,
                                    builder: (context, child) {
                                      final t = _recognition.value;
                                      final pulse = t < .25
                                          ? Curves.easeOutCubic.transform(
                                              t / .25,
                                            )
                                          : 1 -
                                                Curves.easeOutCubic.transform(
                                                  ((t - .25) / (2 / 3 - .25))
                                                      .clamp(0.0, 1.0),
                                                );
                                      return Transform.scale(
                                        key: const ValueKey(
                                          'comic_magnifier_recognition_scale',
                                        ),
                                        scale: 1 + .06 * pulse,
                                        transformHitTests: false,
                                        child: child,
                                      );
                                    },
                                    child: _FloatingComicHandle(
                                      active: _active,
                                      dark: dark,
                                      size: 44,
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
            ],
          );
        },
      ),
    );
  }
}

class _FloatingComicHandle extends StatelessWidget {
  static final _blur = ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8);
  const _FloatingComicHandle({
    required this.active,
    required this.dark,
    required this.size,
  });
  final bool active, dark;
  final double size;
  @override
  Widget build(BuildContext context) => DecoratedBox(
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
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (dark ? const Color(0xFF26313B) : Colors.white).withValues(
              alpha: active ? .18 : .12,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: active ? .7 : .46),
              width: .8,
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
          child: Icon(Icons.zoom_in_rounded, size: 23, color: AppColors.gold),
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
  ]);
  final Size size;
  final double textHeight, speakerHeight, lineHeight;
  final bool inlineSpeaker;
  final double speakerWidth;
  EdgeInsets get padding => inlineSpeaker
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
        !text.contains('\n') &&
        painter.maxIntrinsicWidth + label.maxIntrinsicWidth + 46 <= maxWidth;
    final labelWidth = inline ? label.maxIntrinsicWidth.ceilToDouble() : 0.0;
    final horizontalPadding = inline ? 36.0 : 60.0;
    final verticalPadding = inline ? 12.0 : 32.0;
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
    final height = painter.height;
    final lineHeight =
        painter.computeLineMetrics().firstOrNull?.height ??
        painter.preferredLineHeight;
    painter.dispose();
    label.dispose();
    return ComicLensMetrics(
      Size(
        width,
        math.min(
          height + labelHeight + verticalPadding,
          math.max(44, viewport.height - 16),
        ),
      ),
      height,
      labelHeight,
      lineHeight,
      inline,
      labelWidth,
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
    final shape = _DropClipper(w.direction, _impulse, _settle);
    Widget glass = CustomPaint(
      painter: _GlassPainter(
        w.dark,
        w.overArtwork,
        w.direction,
        _impulse,
        _settle,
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(width: w.metrics.speakerWidth, child: label),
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
      duration: Duration(milliseconds: w.reducedMotion ? 0 : 150),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: .985 + value * .015, child: child),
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
Path _dropPath(Size size, Offset direction, Offset drift) {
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
              y * (size.height / 2 - 6) +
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
  _DropClipper(this.direction, this.impulse, this.settle)
    : super(reclip: settle);
  final Offset direction, impulse;
  final Animation<double> settle;
  @override
  Path getClip(Size size) =>
      _dropPath(size, direction, _settledDrift(impulse, settle));
  @override
  bool shouldReclip(_DropClipper oldClipper) =>
      oldClipper.direction != direction || oldClipper.impulse != impulse;
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(
    this.dark,
    this.overArtwork,
    this.direction,
    this.impulse,
    this.settle,
  ) : super(repaint: settle);
  final bool dark, overArtwork;
  final Offset direction, impulse;
  final Animation<double> settle;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final drift = _settledDrift(impulse, settle);
    final path = _dropPath(size, direction, drift);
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
      oldDelegate.impulse != impulse;
}
