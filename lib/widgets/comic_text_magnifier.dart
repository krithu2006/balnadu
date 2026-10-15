import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../models/comic_page.dart';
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
    // Grid candidates allow the lens to find a gutter rather than assuming
    // that an area above the selected text contains no character's face.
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
      for (final x in [safe.left, safe.right - size.width]) clamp(Offset(x, y)),
    if (previous != null) clamp(previous.topLeft),
  ];
  double score(Rect rect) {
    var value = _distance(target.center, rect) * 4;
    value += _area(rect.intersect(target.inflate(6))) * 12;
    for (final text in textBounds) {
      value += _area(rect.intersect(text.inflate(3))) * 3;
    }
    value +=
        _area(rect.intersect(Rect.fromCircle(center: finger, radius: 35))) * 14;
    for (final pocket in safePockets) {
      value -= _area(rect.intersect(pocket)) * .4;
    }
    if (previous != null) {
      value += (rect.center - previous.center).distance * .35;
    }
    return value;
  }

  final valid = candidates.where(
    (r) =>
        r.left >= safe.left &&
        r.top >= safe.top &&
        r.right <= safe.right &&
        r.bottom <= safe.bottom &&
        !protected.any((e) => e.inflate(3).overlaps(r)) &&
        !excluded.any((e) => e.overlaps(r)),
  );
  return valid.isEmpty
      ? null
      : valid.reduce((a, b) => score(a) <= score(b) ? a : b);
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
  Widget build(BuildContext context) => _ViewingAreaRegistration(
    child: Padding(
      padding: _Scope.of(context)?.readingInset ?? EdgeInsets.zero,
      // Also clip zoomed artwork below the reserved gutter. Its transform is
      // untouched; there can be no painted artwork behind the fallback lens.
      child: ClipRect(child: child),
    ),
  );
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
    required this.readingInset,
    required super.child,
  });
  final _Registry registry;
  final EdgeInsets readingInset;
  static _Scope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scope>();
  @override
  bool updateShouldNotify(_Scope oldWidget) =>
      oldWidget.registry != registry || oldWidget.readingInset != readingInset;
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
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _registry = _Registry();
  final _stageKey = GlobalKey();
  late final AnimationController _return;
  Offset? _finger;
  Offset _returnFrom = Offset.zero;
  Offset _grab = Offset.zero;
  int? _pointer;
  ComicTextTarget? _selected;
  double _readOrigin = 0;
  double _readProgress = 0;
  Rect? _placement;
  bool _animatePlacement = true;
  double _readingInset = 0;
  bool _gutterAtBottom = false;
  bool _gutterQueued = false;
  bool _gutterLayoutPending = false;
  Size? _lastSize;
  Locale? _lastLocale;
  TextScaler? _lastScaler;
  Brightness? _lastBrightness;
  ComicLensMetrics? _metrics;
  ComicLensMetrics? _marginMetrics;
  String? _metricsText, _metricsSpeaker;
  TextStyle? _metricsStyle;
  TextScaler? _metricsScaler;
  Size? _metricsViewport;
  bool _resetQueued = false;
  static const handleSize = 54.0;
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
    _return = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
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
    if (_resetQueued || !_active) return;
    _resetQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resetQueued = false;
      if (mounted) _finish(immediate: true);
    });
  }

  @override
  void didChangeMetrics() => _finish(immediate: true);
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _finish(immediate: true);
  }

  @override
  void dispose() {
    _pointer = null;
    _finger = null;
    WidgetsBinding.instance.removeObserver(this);
    _return.dispose();
    // No OverlayEntry, timer, image or outstanding pointer callback is retained.
    super.dispose();
  }

  Offset _rest(Size size) => Offset(size.width - handleSize - 12, 12);
  Offset _clamp(Offset p, Size size) => Offset(
    p.dx.clamp(8.0, math.max(8, size.width - handleSize - 8)),
    p.dy.clamp(8.0, math.max(8, size.height - handleSize - 8)),
  );
  Offset _handle(Size size) => _finger == null
      ? (_return.isAnimating
            ? Offset.lerp(
                _returnFrom,
                _rest(size),
                Curves.easeOutCubic.transform(_return.value),
              )!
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
    _return.stop();
    setState(() {
      _pointer = event.pointer;
      _finger = point;
      _selected = null;
      _placement = null;
    });
    widget.onActiveChanged(true);
    _move(event.position);
  }

  void _move(Offset global) {
    if (!mounted || !_active || _resetQueued) return;
    final point = _stage.globalToLocal(global);
    final viewport = Offset.zero & _stage.size;
    final targets = _targets()
        .where((t) => viewport.overlaps(t.bounds))
        .toList();
    final selected = selectComicText(point, targets, previousId: _selected?.id);
    if (selected?.id != _selected?.id) {
      // Entering the magnetic radius from the side is still target acquisition,
      // not a request to advance a long passage. Anchor at its reading centre.
      _readOrigin = selected?.bounds.center.dx ?? point.dx;
      _readProgress = 0;
    } else if (selected != null) {
      _readProgress =
          ((point.dx - _readOrigin) / math.max(40, selected.bounds.width * .5))
              .clamp(0.0, 1.0);
    }
    setState(() {
      _finger = point;
      _selected = selected;
      if (selected == null) _placement = null;
    });
  }

  void _finish({bool immediate = false}) {
    if (!_active || !mounted) return;
    _returnFrom = _handle(_lastSize ?? _stage.size);
    setState(() {
      _pointer = null;
      _finger = null;
      _selected = null;
      _placement = null;
      _readingInset = 0;
      _gutterLayoutPending = false;
    });
    widget.onActiveChanged(false);
    if (!immediate && !_reduced) {
      _return.forward(from: 0);
    } else {
      _return.stop();
    }
  }

  void _reserveGutter(double height) {
    if (_gutterQueued || _readingInset > 0 || _registry.viewingAreas.isEmpty) {
      return;
    }
    _gutterQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _gutterQueued = false;
      if (!mounted || !_active) return;
      setState(() {
        _readingInset = height + 22;
        final area = _registry.viewingAreas.first;
        final viewing = _rect(area);
        // Prefer the end nearest the selection when the held handle clears it.
        final topClear =
            _finger!.dy - handleSize / 2 - 5 > viewing.top + _readingInset;
        final bottomClear =
            _finger!.dy + handleSize / 2 + 5 < viewing.bottom - _readingInset;
        _gutterAtBottom =
            !topClear || (bottomClear && _finger!.dy > viewing.center.dy);
        _gutterLayoutPending = true;
      });
      // Registered panel/target transforms are available after this layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _active) setState(() => _gutterLayoutPending = false);
      });
    });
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
      readingInset: EdgeInsets.only(
        top: _gutterAtBottom ? 0 : _readingInset,
        bottom: _gutterAtBottom ? _readingInset : 0,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (_lastSize != null && _lastSize != size) _queueReset();
          _lastSize = size;
          final target = _resetQueued || _gutterLayoutPending
              ? null
              : _targets().where((t) => t.id == _selected?.id).firstOrNull;
          final targets = target == null ? <ComicTextTarget>[] : _targets();
          final area = _registry.viewingAreas
              .where((r) => r.attached && r.hasSize)
              .firstOrNull;
          final viewing = area == null
              ? Offset.zero & size
              : _rect(area).intersect(Offset.zero & size);
          final artworkViewport = Rect.fromLTRB(
            viewing.left,
            viewing.top + (_gutterAtBottom ? 0 : _readingInset),
            viewing.right,
            viewing.bottom - (_gutterAtBottom ? _readingInset : 0),
          );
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
          final style = AppFonts.body(
            locale,
            base: TextStyle(
              inherit: false,
              fontSize: 19,
              height: 1.42,
              fontWeight: FontWeight.w700,
              color: dark ? const Color(0xFFFFF5E5) : const Color(0xFF251A13),
              shadows: [
                Shadow(
                  color: (dark ? Colors.black : Colors.white).withValues(
                    alpha: .28,
                  ),
                  blurRadius: 1.2,
                  offset: const Offset(0, .4),
                ),
              ],
            ),
          );
          final scaler = MediaQuery.textScalerOf(context);
          if (target != null &&
              (_metricsText != target.text ||
                  _metricsSpeaker != target.speaker ||
                  _metricsStyle != style ||
                  _metricsScaler != scaler ||
                  _metricsViewport != viewing.size)) {
            _metricsText = target.text;
            _metricsSpeaker = target.speaker;
            _metricsStyle = style;
            _metricsScaler = scaler;
            _metricsViewport = viewing.size;
            _metrics = ComicLensMetrics.measure(
              text: target.text,
              speaker: target.speaker,
              style: style,
              scaler: scaler,
              viewport: viewing.size,
              direction: Directionality.of(context),
            );
            _marginMetrics = null;
          }
          var measure = target == null ? null : _metrics;
          if (target != null && measure != null) {
            final prior = _placement;
            final handle = (_handle(size) & const Size(handleSize, handleSize))
                .inflate(5);
            final avoid = <Rect>[
              for (final p in panels)
                // No guessed face/centre detection: an unreviewed illustration
                // is protected in full until it has authored artwork geometry.
                if (authoredZones(p).isEmpty)
                  _rect(p).intersect(artworkViewport)
                else
                  for (final z in authoredZones(p))
                    zone(p, z).intersect(artworkViewport),
            ].where((r) => !r.isEmpty).toList();
            final text = [for (final t in targets) t.bounds];
            Rect? locate(ComicLensMetrics metrics) => placeComicLens(
              viewport: viewing,
              size: metrics.size,
              finger: _finger!,
              target: target.bounds,
              previous: prior,
              excluded: [handle],
              artwork: [for (final p in panels) _rect(p)],
              textBounds: text,
              protected: avoid,
              safePockets: [
                for (final p in panels)
                  for (final z in p.data.panel.magnifierSafeZones) zone(p, z),
              ],
            );
            double cost(Rect? r) => r == null
                ? double.infinity
                : _distance(target.bounds.center, r) * 4 +
                      _area(r.intersect(target.bounds.inflate(6))) * 12 +
                      text.fold(
                        0.0,
                        (v, a) => v + _area(r.intersect(a.inflate(3))) * 3,
                      );
            _placement = locate(measure);
            // A dense illustration may have no large empty pocket. Try a
            // two-line reading window at the SAME font size before accepting
            // distant placement or obscuring a reviewed face/action region.
            final compact = measure.compact();
            if (compact.size.height < measure.size.height) {
              final alternate = locate(compact);
              if (cost(alternate) + 120 < cost(_placement)) {
                measure = compact;
                _placement = alternate;
              }
            }
            // Dense pages have narrow clear margins. Keep the same type size
            // in a two-line window, with the speaker beside it, rather than
            // accepting ANY collision with protected illustration or controls.
            if (_placement == null) {
              final marginWindow = _marginMetrics ??= ComicLensMetrics.measure(
                text: target.text,
                speaker: target.speaker,
                style: style,
                scaler: scaler,
                viewport: viewing.size,
                direction: Directionality.of(context),
                marginWindow: true,
              );
              measure = marginWindow;
              _placement = locate(marginWindow);
              if (_placement == null) _reserveGutter(marginWindow.size.height);
            }
            _animatePlacement =
                prior == null ||
                _placement == null ||
                ![
                  handle,
                  ...avoid.map((r) => r.inflate(3)),
                ].any((r) => prior.expandToInclude(_placement!).overlaps(r));
          }
          return Stack(
            key: _stageKey,
            clipBehavior: Clip.hardEdge,
            children: [
              widget.child,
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
                          color: AppColors.gold.withValues(alpha: .9),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedPositioned.fromRect(
                  duration: Duration(
                    milliseconds: _reduced || !_animatePlacement ? 0 : 90,
                  ),
                  curve: Curves.easeOutCubic,
                  rect: _placement!,
                  child: IgnorePointer(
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
                      reducedMotion: _reduced,
                      readingProgress: _readProgress,
                      dragPosition: _finger!,
                      direction: target.bounds.center - _placement!.center,
                    ),
                  ),
                ),
              ],
              AnimatedBuilder(
                animation: _return,
                builder: (context, child) {
                  final position = _handle(size);
                  return Positioned(
                    left: position.dx,
                    top: position.dy,
                    child: child!,
                  );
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
                    if (e.pointer == _pointer) _finish();
                  },
                  child: Semantics(
                    key: const ValueKey('comic_magnifier_button'),
                    label: hint,
                    // Comic overlays retain their own screen-reader text semantics.
                    child: Tooltip(
                      message: hint,
                      triggerMode: TooltipTriggerMode.manual,
                      child: Container(
                        width: handleSize,
                        height: handleSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.glassFill,
                          border: Border.all(
                            color: _active
                                ? AppColors.gold
                                : AppColors.glassBorder,
                            width: _active ? 1.1 : .8,
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(
                                alpha: _active ? .26 : .18,
                              ),
                              Colors.white.withValues(alpha: .03),
                            ],
                          ),
                        ),
                        child: Icon(
                          Icons.zoom_in_rounded,
                          color: dark ? ComicInk.chrome : AppColors.maroonDeep,
                          size: 27,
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

@immutable
class ComicLensMetrics {
  const ComicLensMetrics(
    this.size,
    this.textHeight,
    this.speakerHeight, [
    this.lineHeight = 27,
    this.marginWindow = false,
    this.speakerWidth = 0,
  ]);
  final Size size;
  final double textHeight, speakerHeight, lineHeight;
  final bool marginWindow;
  final double speakerWidth;
  EdgeInsets get padding => EdgeInsets.symmetric(
    horizontal: 30,
    vertical: marginWindow ? _windowPadding(lineHeight) : 22,
  );
  static double _windowPadding(double lineHeight) =>
      math.max(18.0, (lineHeight * .15 + 12).ceilToDouble());
  ComicLensMetrics compact() => ComicLensMetrics(
    Size(
      size.width,
      math.min(
        size.height,
        math.min(textHeight, lineHeight * 2) + speakerHeight + 44,
      ),
    ),
    textHeight,
    speakerHeight,
    lineHeight,
  );
  static ComicLensMetrics measure({
    required String text,
    required String speaker,
    required TextStyle style,
    required TextScaler scaler,
    required Size viewport,
    required TextDirection direction,
    bool marginWindow = false,
  }) {
    final maxWidth = math.min(286.0, viewport.width - 20);
    final maxHeight = math.min(210.0, math.max(84.0, viewport.height * .31));
    final bodyStyle = marginWindow ? style.copyWith(height: 1.2) : style;
    final painter = TextPainter(
      text: TextSpan(text: text, style: bodyStyle),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: maxWidth - 60);
    // Round up with a little shaping slack, so measuring an intrinsic line
    // cannot wrap a final word when the same text is laid out by Text.
    final width =
        (marginWindow
                ? maxWidth
                : painter.maxIntrinsicWidth.ceilToDouble() + 62)
            .clamp(math.min(148.0, maxWidth), maxWidth);
    painter.layout(maxWidth: width - 60);
    final label = TextPainter(
      text: TextSpan(
        text: speaker,
        style: style.copyWith(fontSize: 12, height: 1.4),
      ),
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: width - 60);
    final labelHeight = speaker.isEmpty ? 0.0 : label.height + 6;
    final speakerWidth = marginWindow && speaker.isNotEmpty
        ? math.min(68.0, label.maxIntrinsicWidth.ceilToDouble()) + 8
        : 0.0;
    if (marginWindow) painter.layout(maxWidth: width - 60 - speakerWidth);
    final height = painter.height;
    final lineHeight =
        painter.computeLineMetrics().firstOrNull?.height ??
        painter.preferredLineHeight;
    painter.dispose();
    label.dispose();
    return ComicLensMetrics(
      Size(
        width.toDouble(),
        marginWindow
            ? math.min(height, lineHeight * 2) + _windowPadding(lineHeight) * 2
            : height + labelHeight + 44 <= maxHeight
            ? height + labelHeight + 44
            : math.max(
                        1,
                        ((maxHeight - labelHeight - 44) / lineHeight).floor(),
                      ) *
                      lineHeight +
                  labelHeight +
                  44,
      ),
      height,
      marginWindow ? 0 : labelHeight,
      lineHeight,
      marginWindow,
      speakerWidth,
    );
  }
}

/// A single clipped live backdrop, with no blur or copied-page image. The
/// supported Impeller path refracts it; other renderers retain clear glass.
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
  });
  final ComicTextTarget target;
  final ComicLensMetrics metrics;
  final TextStyle style;
  final TextScaler scaler;
  final bool dark, reducedMotion;
  final bool overArtwork;
  final double readingProgress;
  final Offset direction;
  final Offset dragPosition;
  @override
  State<ComicLiquidLens> createState() => _ComicLiquidLensState();
}

class _ComicLiquidLensState extends State<ComicLiquidLens>
    with SingleTickerProviderStateMixin {
  static Future<ui.FragmentProgram>? _program;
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
      painter: _GlassPainter(w.dark, w.direction, _impulse, _settle),
      child: const SizedBox.expand(),
    );
    if (_shader != null && ui.ImageFilter.isShaderFilterSupported) {
      glass = BackdropFilter(
        filter: ui.ImageFilter.shader(_shader!),
        child: glass,
      );
    }
    final available = w.metrics.size.height - w.metrics.padding.vertical;
    final body = _contrastText(
      w.target.text,
      const ValueKey('comic_lens_text'),
      w.metrics.marginWindow ? w.style.copyWith(height: 1.2) : w.style,
    );
    Widget window(Widget content) => ClipRect(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: _ReadingWindow(
          key: ValueKey((w.target.id, w.metrics.marginWindow)),
          overflow: math.max(
            0,
            w.metrics.textHeight + w.metrics.speakerHeight - available,
          ),
          reduced: w.reducedMotion,
          manualProgress: w.readingProgress,
          child: content,
        ),
      ),
    );
    final label = _contrastText(
      w.target.speaker,
      const ValueKey('comic_lens_speaker'),
      w.style.copyWith(fontSize: 12, height: 1.4),
      singleLine: w.metrics.marginWindow,
    );
    final content = w.metrics.marginWindow
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (w.target.speaker.isNotEmpty)
                SizedBox(
                  width: w.metrics.speakerWidth,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: label,
                  ),
                ),
              Expanded(child: window(body)),
            ],
          )
        : window(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (w.target.speaker.isNotEmpty) ...[
                  label,
                  const SizedBox(height: 6),
                ],
                body,
              ],
            ),
          );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: w.reducedMotion ? 0 : 120),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: .97 + value * .03, child: child),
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

  // Margin text needs only its theme ink. Over reviewed clear artwork use a
  // restrained sub-pixel halo, never the previous heavy opaque glyph outline.
  Widget _contrastText(
    String text,
    Key key,
    TextStyle style, {
    bool singleLine = false,
  }) => Stack(
    children: [
      if (widget.overArtwork)
        ExcludeSemantics(
          child: Text(
            text,
            maxLines: singleLine ? 1 : null,
            softWrap: !singleLine,
            overflow: singleLine ? TextOverflow.fade : TextOverflow.clip,
            textScaler: widget.scaler,
            style: style.copyWith(
              color: null,
              shadows: const [],
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = .3
                ..strokeJoin = StrokeJoin.round
                ..color =
                    (widget.dark
                            ? const Color(0xFF211A16)
                            : const Color(0xFFFFFAEE))
                        .withValues(alpha: .45),
            ),
          ),
        ),
      Text(
        text,
        key: key,
        textScaler: widget.scaler,
        style: style,
        maxLines: singleLine ? 1 : null,
        softWrap: !singleLine,
        overflow: singleLine ? TextOverflow.fade : TextOverflow.clip,
      ),
    ],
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
    final x = soft(c, .25), y = soft(s, .66);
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
              y * (size.height / 2 - 8) +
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
  _GlassPainter(this.dark, this.direction, this.impulse, this.settle)
    : super(repaint: settle);
  final bool dark;
  final Offset direction, impulse;
  final Animation<double> settle;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final drift = _settledDrift(impulse, settle);
    final path = _dropPath(size, direction, drift);
    // Only 1–5% tint inside. Most of the optical treatment is at the edge.
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-.8 + drift.dx * .04, -1),
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: .05),
            Colors.white.withValues(alpha: .012),
            AppColors.gold.withValues(alpha: dark ? .018 : .025),
            Colors.white.withValues(alpha: .045),
          ],
          stops: const [0, .3, .8, 1],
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
            const Color(0xFFE5D2AC).withValues(alpha: .3),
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
      oldDelegate.direction != direction ||
      oldDelegate.impulse != impulse;
}
