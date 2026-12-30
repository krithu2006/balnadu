import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

// The original route stays current until the surface has returned to its source.
// A second activation retargets it instead of pushing another glass surface.
final _homeMenus = Expando<HomeUtilityMenuRoute<dynamic>>();

class _MenuStateChanges extends ChangeNotifier {
  void changed() => notifyListeners();
}

/// A stable layout anchor outside the existing button's press transform.
class HomeMenuAnchor {
  HomeMenuAnchor._();

  final _key = GlobalKey();
  final _open = ValueNotifier(false);
  VoidCallback? _onDispose;
  bool _disposed = false;

  bool get isOpen => _open.value;

  Rect? _bounds(NavigatorState navigator) {
    final source = _key.currentContext?.findRenderObject();
    final overlay = navigator.overlay?.context.findRenderObject();
    if (source is! RenderBox || overlay is! RenderBox || !source.hasSize) {
      return null;
    }
    return source.localToGlobal(Offset.zero, ancestor: overlay) & source.size;
  }

  void _setOpen(bool hidden) {
    if (!_disposed && _open.value != hidden) _open.value = hidden;
  }

  void _dispose() {
    _disposed = true;
    _open.dispose();
    final dismiss = _onDispose;
    if (dismiss != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => dismiss());
    }
  }
}

class HomeUtilityMenuAnchor extends StatefulWidget {
  const HomeUtilityMenuAnchor({super.key, required this.builder});

  final Widget Function(BuildContext context, HomeMenuAnchor anchor) builder;

  @override
  State<HomeUtilityMenuAnchor> createState() => _HomeUtilityMenuAnchorState();
}

class _HomeUtilityMenuAnchorState extends State<HomeUtilityMenuAnchor> {
  final _anchor = HomeMenuAnchor._();

  @override
  void dispose() {
    _anchor._dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _anchor._open,
    builder: (context, open, _) => KeyedSubtree(
      key: _anchor._key,
      child: widget.builder(context, _anchor),
    ),
  );
}

bool _reduceMenuMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);

Future<T?> showHomeUtilityMenu<T>({
  required BuildContext context,
  required HomeMenuAnchor anchor,
  required RoutePageBuilder pageBuilder,
  required Color barrierColor,
  required String barrierLabel,
  required String triggerLabel,
}) {
  if (!context.mounted) return Future<T?>.value();
  final navigator = Navigator.of(context, rootNavigator: true);
  final existing = _homeMenus[navigator];
  if (existing != null) {
    existing._toggleAtTrigger();
    // Only the original caller owns the eventual navigation result.
    return Future<T?>.value();
  }
  final trigger = anchor._bounds(navigator);
  if (trigger == null || trigger.isEmpty) return Future<T?>.value();
  final route = HomeUtilityMenuRoute<T>(
    anchor: anchor,
    triggerRect: trigger,
    pageBuilder: pageBuilder,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    triggerLabel: triggerLabel,
    reducedMotion: _reduceMenuMotion(context),
  );
  _homeMenus[navigator] = route;
  anchor._setOpen(true);
  anchor._onDispose = route.dismiss;
  unawaited(
    route.completed.then((_) {
      anchor._setOpen(false);
      anchor._onDispose = null;
      if (identical(_homeMenus[navigator], route)) _homeMenus[navigator] = null;
    }),
  );
  return navigator.push<T>(route);
}

enum PanelPlacement { home, discovery, language, profile }

Rect? _panelBounds(BuildContext? origin, NavigatorState navigator) {
  if (origin == null || !origin.mounted) return null;
  final source = origin.findRenderObject();
  final overlay = navigator.overlay?.context.findRenderObject();
  if (source is! RenderBox ||
      !source.attached ||
      !source.hasSize ||
      overlay is! RenderBox) {
    return null;
  }
  return MatrixUtils.transformRect(
    source.getTransformTo(overlay),
    Offset.zero & source.size,
  );
}

Future<T?> showAnchoredPanel<T>({
  required BuildContext origin,
  required PanelPlacement placement,
  required Color barrierColor,
  required WidgetBuilder builder,
  String? barrierLabel,
}) {
  final navigator = Navigator.of(origin, rootNavigator: true);
  final bounds = _panelBounds(origin, navigator);
  if (bounds == null || ModalRoute.isCurrentOf(origin) == false) {
    return Future.value();
  }
  final label =
      barrierLabel ?? MaterialLocalizations.of(origin).modalBarrierDismissLabel;
  return navigator.push(
    HomeUtilityMenuRoute<T>(
      anchor: null,
      origin: origin,
      placement: placement,
      triggerRect: bounds,
      reducedMotion: _reduceMenuMotion(origin),
      triggerLabel: label,
      barrierColor: barrierColor,
      barrierLabel: label,
      pageBuilder: (context, _, _) => builder(context),
    ),
  );
}

/// Native modal focus, Escape, Back and the dismissible barrier are retained.
/// Pop is committed only after the SAME progress/geometry returns to zero.
class HomeUtilityMenuRoute<T> extends RawDialogRoute<T> {
  HomeUtilityMenuRoute({
    required this._anchor,
    this.origin,
    this.placement = PanelPlacement.home,
    required Rect triggerRect,
    required super.pageBuilder,
    required Color barrierColor,
    required String barrierLabel,
    required this.triggerLabel,
    required this._reducedMotion,
  }) : _triggerRect = triggerRect,
       _expandedRect = triggerRect,
       super(
         barrierDismissible: true,
         barrierColor: barrierColor,
         barrierLabel: barrierLabel,
         transitionDuration: Duration.zero,
         transitionBuilder: (context, animation, secondaryAnimation, child) =>
             child,
       );

  // Match the actual Demo 05 expansion; no shared button physics are changed.
  static final openingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 320,
    ratio: .9,
  );
  static final closingSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: .9,
  );

  final HomeMenuAnchor? _anchor;
  final BuildContext? origin;
  final PanelPlacement placement;
  Rect _triggerRect;
  final String triggerLabel;
  final _stateChanges = _MenuStateChanges();
  late final AnimationController _progress;
  Rect _expandedRect;
  bool _reducedMotion;
  bool _closing = false;
  bool _triggerReady = false;
  bool _disposed = false;
  bool _allowFinalPop = false;
  bool _actionCommitted = false;
  bool _finishScheduled = false;
  bool _popRequestedThisTurn = false;
  int _generation = 0;
  T? _pendingResult;

  Animation<double> get progress => _progress.view;
  Animation<double> get progressAnimation => progress;
  Listenable get _repaint => Listenable.merge([_progress, _stateChanges]);
  double get _t => _progress.value.clamp(0.0, 1.0);
  Rect get triggerRect => _triggerRect;
  Rect get expandedRect => _expandedRect;
  Rect get currentRect => Rect.lerp(triggerRect, _expandedRect, _t)!;
  double get currentRadius => lerpDouble(25, switch (placement) {
    PanelPlacement.discovery => 26,
    PanelPlacement.language => 22,
    _ => 28,
  }, _t)!;
  double get fillProgress => const Cubic(.23, 1, .32, 1).transform(_t);
  double get contentOpacity => ((_t - .35) / .65).clamp(0.0, 1.0);
  bool get closing => _closing;

  /// Menu callbacks are idempotent even when invoked twice synchronously.
  void dismiss([T? result]) {
    if (!_disposed && !_closing && isCurrent) navigator?.pop<T>(result);
  }

  @override
  AnimationController createAnimationController() {
    _progress = AnimationController.unbounded(
      vsync: navigator!,
      value: _reducedMotion ? 1 : 0,
      debugLabel: 'Home utility button-menu morph progress',
    );
    return super.createAnimationController();
  }

  @override
  TickerFuture didPush() {
    final result = super.didPush();
    _retarget(1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerReady = true);
    return result;
  }

  void _retarget(double target) {
    final generation = ++_generation;
    _finishScheduled = false;
    if (_reducedMotion) {
      _progress.value = target;
      if (target == 0) _scheduleFinalPop(generation);
      return;
    }
    // Read speed before replacing the simulation, so either reversal is C1.
    final velocity = _progress.velocity;
    final ticking = _progress.animateWith(
      SpringSimulation(
        target == 1 ? openingSpring : closingSpring,
        _progress.value,
        target,
        velocity,
        tolerance: const Tolerance(distance: .001, velocity: .01),
        snapToEnd: true,
      ),
    );
    ticking.whenCompleteOrCancel(() {
      if (_disposed || generation != _generation) return;
      if (target == 0 && _closing && _progress.value == 0) {
        _scheduleFinalPop(generation);
      }
    });
  }

  void reopen() {
    if (_disposed || _allowFinalPop || _actionCommitted || !_closing) return;
    _closing = false;
    _pendingResult = null;
    _retarget(1);
    _stateChanges.changed();
  }

  void _toggleAtTrigger() {
    if (!_triggerReady) return;
    if (_closing) {
      reopen();
    } else {
      dismiss();
    }
  }

  @override
  bool didPop(T? result) {
    if (_allowFinalPop) return super.didPop(result);
    if (_disposed) return false;
    // Navigator.popUntil retries didPop synchronously while this route stays
    // current. Such a structural stack unwind cannot wait for an async morph.
    // Ordinary pointer/Back events arrive in separate event-loop turns.
    if (_closing && _popRequestedThisTurn) {
      ++_generation;
      _allowFinalPop = true;
      _pendingResult = null;
      return super.didPop(null);
    }
    _popRequestedThisTurn = true;
    scheduleMicrotask(() => _popRequestedThisTurn = false);
    // Repeated outside/Back events cannot erase an accepted destination.
    if (!_actionCommitted && result != null) {
      _pendingResult = result;
      _actionCommitted = true;
    }
    if (!_closing) {
      // A settled menu may have survived an orientation/viewport change.
      // At progress one changing only the source leaves the visible rectangle
      // untouched and returns to the real button's updated resting position.
      // Never remeasure mid-flight: that would change the interruption path.
      if (_progress.value == 1 && navigator != null) {
        _triggerRect =
            _anchor?._bounds(navigator!) ??
            _panelBounds(origin, navigator!) ??
            _triggerRect;
      }
      _closing = true;
      _retarget(0);
      _stateChanges.changed();
    }
    return false;
  }

  void _scheduleFinalPop(int generation) {
    if (_finishScheduled || _disposed || generation != _generation) return;
    _finishScheduled = true;
    // Keep a real compact-endpoint paint before handing the surface back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed || generation != _generation || !_closing) return;
      if (!isCurrent) {
        _finishScheduled = false;
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_disposed || generation != _generation || !_closing) return;
        _finishScheduled = false;
        if (!isCurrent) return;
        _allowFinalPop = true;
        navigator?.pop<T>(_pendingResult);
      });
      WidgetsBinding.instance.scheduleFrame();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void didPopNext(Route<dynamic> nextRoute) {
    super.didPopNext(nextRoute);
    if (_closing && _progress.value == 0) _scheduleFinalPop(_generation);
  }

  @override
  Widget buildModalBarrier() => AnimatedBuilder(
    animation: _progress,
    builder: (context, _) {
      final barrier = ModalBarrier(
        color: Color.lerp(Colors.transparent, barrierColor, _t),
        dismissible: true,
        semanticsLabel: barrierLabel,
        barrierSemanticsDismissible: semanticsDismissible,
      );
      if (placement != PanelPlacement.home) {
        return Stack(
          fit: StackFit.expand,
          children: [
            barrier,
            Positioned.fromRect(
              rect: triggerRect,
              child: GestureDetector(
                excludeFromSemantics: true,
                behavior: HitTestBehavior.opaque,
                onTap: _toggleAtTrigger,
              ),
            ),
          ],
        );
      }
      return _MenuBarrierPassThrough(
        trigger: navigator == null
            ? triggerRect
            : _anchor!._bounds(navigator!) ?? triggerRect,
        child: barrier,
      );
    },
  );

  void updateReducedMotion(bool reduced) {
    if (_reducedMotion == reduced) return;
    _reducedMotion = reduced;
    // Inherited accessibility updates happen in build; retarget after that.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed && reduced) _retarget(_closing ? 0 : 1);
    });
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _anchor?._setOpen(false);
    _progress.dispose();
    _stateChanges.dispose();
    super.dispose();
  }
}

Widget _reveal(HomeUtilityMenuRoute<dynamic> route, Widget? content) {
  final visible = route.contentOpacity > 0;
  final focusable = !route.closing && route.contentOpacity > .9;
  return IgnorePointer(
    ignoring: route.closing || !visible,
    child: ExcludeFocus(
      excluding: !focusable,
      child: ExcludeSemantics(
        excluding: !focusable,
        child: Opacity(
          key: const ValueKey('home_menu_fade'),
          opacity: route.contentOpacity,
          child: Transform.translate(
            offset: Offset(
              6 * (1 - route.contentOpacity),
              -8 * (1 - route.contentOpacity),
            ),
            child: content,
          ),
        ),
      ),
    ),
  );
}

/// Keep the live optical material separate from the fixed-size contents.
class AnchoredPanel extends StatelessWidget {
  const AnchoredPanel({super.key, required this.surface, required this.child});
  final Widget Function(BorderRadius) surface;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)! as HomeUtilityMenuRoute<dynamic>;
    route.updateReducedMotion(_reduceMenuMotion(context));
    final padding = MediaQuery.paddingOf(context);
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: route._repaint,
        child: RepaintBoundary(child: child),
        builder: (context, content) => _HomeMenuMorphLayout(
          route: route,
          progress: route._t,
          padding: padding,
          children: [
            surface(BorderRadius.circular(route.currentRadius)),
            _reveal(route, content),
          ],
        ),
      ),
    );
  }
}

/// One changing glass surface; full-sized contents are clipped, never scaled.
class HomeUtilityMenuTransition extends StatelessWidget {
  const HomeUtilityMenuTransition({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context)! as HomeUtilityMenuRoute<dynamic>;
    route.updateReducedMotion(_reduceMenuMotion(context));
    final material = child as Material;
    final panel = material.child! as GlassSurface;
    final padding = MediaQuery.paddingOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final content = Material(
      color: material.color,
      type: material.type,
      child: Padding(
        padding: panel.padding ?? EdgeInsets.zero,
        child: panel.child,
      ),
    );
    return AnimatedBuilder(
      animation: route._repaint,
      child: RepaintBoundary(child: content),
      builder: (context, content) {
        final t = route._t;
        // Material develops ahead of geometry so a still-large closing surface
        // retains its weight. Both directions use this same endpoint-preserving
        // curve; contents keep their independent, original reveal/fade.
        final fillProgress = route.fillProgress;
        final rim =
            panel.border ??
            Border.all(color: AppColors.glassFloatingRim, width: 1);
        final shadow =
            panel.boxShadow ??
            (dark ? AppColors.glassShadowLifted : AppColors.glassShadow);
        return Stack(
          fit: StackFit.expand,
          children: [
            _HomeMenuMorphLayout(
              route: route,
              progress: t,
              padding: padding,
              children: [
                SizedBox(
                  key: const ValueKey('home_menu_morph_surface'),
                  child: GlassSurface(
                    lens: Lens.menu,
                    key: panel.key,
                    blurSigma: lerpDouble(
                      AppColors.glassBlur,
                      panel.blurSigma,
                      t,
                    )!,
                    borderRadius: BorderRadius.circular(route.currentRadius),
                    fill: Color.lerp(
                      AppColors.creamCard.withValues(alpha: dark ? .18 : .12),
                      panel.fill ?? AppColors.glassFill,
                      fillProgress,
                    ),
                    border: BoxBorder.lerp(
                      Border.all(
                        color: AppColors.glassSpecular.withValues(alpha: .18),
                        width: .7,
                      ),
                      rim,
                      t,
                    ),
                    // Even zero-alpha shadow entries create a compositing
                    // layer that changes the backdrop at the compact endpoint.
                    boxShadow: t == 0
                        ? const []
                        : BoxShadow.lerpList(const [], shadow, t),
                    sheen: panel.sheen,
                    child: const SizedBox.expand(),
                  ),
                ),
                _reveal(route, content),
              ],
            ),
          ],
        );
      },
    );
  }
}

// The modal barrier dismisses outside taps while the real trigger keeps its
// own pointer, hover and press behavior throughout the menu transition.
class _MenuBarrierPassThrough extends SingleChildRenderObjectWidget {
  const _MenuBarrierPassThrough({required this.trigger, required super.child});

  final Rect trigger;

  @override
  _MenuBarrierBox createRenderObject(BuildContext context) =>
      _MenuBarrierBox(trigger);

  @override
  void updateRenderObject(BuildContext context, _MenuBarrierBox renderObject) {
    renderObject.trigger = trigger;
  }
}

class _MenuBarrierBox extends RenderProxyBox {
  _MenuBarrierBox(this.trigger);
  Rect trigger;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !trigger.contains(position) && super.hitTest(result, position: position);
}

class _HomeMenuMorphLayout extends MultiChildRenderObjectWidget {
  const _HomeMenuMorphLayout({
    required this.route,
    required this.progress,
    required this.padding,
    required super.children,
  });

  final HomeUtilityMenuRoute<dynamic> route;
  final double progress;
  final EdgeInsets padding;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _HomeMenuMorphBox(route: route, progress: progress, padding: padding);

  @override
  void updateRenderObject(
    BuildContext context,
    _HomeMenuMorphBox renderObject,
  ) {
    renderObject
      ..route = route
      ..progress = progress
      ..padding = padding;
  }
}

class _MorphParentData extends ContainerBoxParentData<RenderBox> {}

class _HomeMenuMorphBox extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MorphParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MorphParentData> {
  _HomeMenuMorphBox({
    required this._route,
    required this._progress,
    required this._padding,
  });

  HomeUtilityMenuRoute<dynamic> _route;
  double _progress;
  EdgeInsets _padding;
  Rect _liveRect = Rect.zero;

  set route(HomeUtilityMenuRoute<dynamic> value) {
    if (_route == value) return;
    _route = value;
    markNeedsLayout();
  }

  set progress(double value) {
    if (_progress == value) return;
    _progress = value;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  set padding(EdgeInsets value) {
    if (_padding == value) return;
    _padding = value;
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MorphParentData) {
      child.parentData = _MorphParentData();
    }
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final glass = firstChild!;
    final contents = childAfter(glass)!;
    if (_route.placement == PanelPlacement.home) {
      final width = math.min(
        294.0,
        math.max(0.0, size.width - _padding.horizontal - 32),
      );
      final maxHeight = math.max(0.0, size.height - _padding.vertical - 88);
      // The target layout is identical at every progress and in both directions.
      contents.layout(
        BoxConstraints(minWidth: width, maxWidth: width, maxHeight: maxHeight),
        parentUsesSize: true,
      );
      _route._expandedRect = Rect.fromLTWH(
        size.width - _padding.right - 16 - width,
        _padding.top + 72,
        width,
        contents.size.height,
      );
    } else {
      final language = _route.placement == PanelPlacement.language;
      final profile = _route.placement == PanelPlacement.profile;
      final inset = language ? 8.0 : 20.0;
      final safe = profile
          ? EdgeInsets.fromLTRB(
              math.max(22, _padding.left),
              math.max(24, _padding.top),
              math.max(22, _padding.right),
              math.max(24, _padding.bottom),
            )
          : _padding +
                EdgeInsets.symmetric(
                  horizontal: inset,
                  vertical: language ? 8 : 14,
                );
      final area = safe.deflateRect(Offset.zero & size);
      final width = math.max(
        0.0,
        math.min(
          area.width,
          language
              ? 184.0
              : profile
              ? 520.0
              : 420.0,
        ),
      );
      final height = profile
          ? area.height * .84
          : language
          ? area.height
          : math.min(
              area.height,
              math.min(680.0, (size.height * .94).floorToDouble()),
            );
      contents.layout(
        BoxConstraints(
          minWidth: width,
          maxWidth: width,
          maxHeight: math.max(0, height),
        ),
        parentUsesSize: true,
      );
      final anchor = _route.triggerRect;
      final h = contents.size.height;
      _route._expandedRect = language
          ? Rect.fromLTWH(
              (anchor.center.dx > area.center.dx
                      ? anchor.right - width
                      : anchor.left)
                  .clamp(area.left, math.max(area.left, area.right - width)),
              (anchor.bottom + 14).clamp(
                area.top,
                math.max(area.top, area.bottom - h),
              ),
              width,
              h,
            )
          : Rect.fromCenter(center: area.center, width: width, height: h);
    }
    _liveRect = Rect.lerp(_route.triggerRect, _route.expandedRect, _progress)!;
    glass.layout(BoxConstraints.tight(_liveRect.size));
    for (final child in [glass, contents]) {
      (child.parentData! as _MorphParentData).offset = _liveRect.topLeft;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final glass = firstChild!;
    final contents = childAfter(glass)!;
    // Once the moving panel clears its anchor, a full-screen path clip
    // no longer excludes any pixels. Keep the rounded contents clip local.
    final trigger = _route.triggerRect.inflate(1);
    if (_route.placement != PanelPlacement.home ||
        !trigger.overlaps(_liveRect.inflate(32))) {
      _paintPanel(context, offset, glass, contents);
      return;
    }
    final outsideTrigger = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(
        RRect.fromRectAndRadius(
          _route.triggerRect.inflate(1),
          const Radius.circular(26),
        ),
      );
    context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      outsideTrigger,
      (context, offset) => _paintPanel(context, offset, glass, contents),
    );
  }

  void _paintPanel(
    PaintingContext context,
    Offset offset,
    RenderBox glass,
    RenderBox contents,
  ) {
    context.paintChild(glass, offset + _liveRect.topLeft);
    context.pushClipRRect(
      needsCompositing,
      offset,
      _liveRect,
      BorderRadius.circular(_route.currentRadius).toRRect(_liveRect),
      (context, offset) {
        context.paintChild(contents, offset + _liveRect.topLeft);
      },
    );
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      child == firstChild ? null : _liveRect;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (((_route.closing || _route.placement == PanelPlacement.home) &&
            _route.triggerRect.contains(position)) ||
        !BorderRadius.circular(
          _route.currentRadius,
        ).toRRect(_liveRect).contains(position)) {
      return false;
    }
    return defaultHitTestChildren(result, position: position);
  }

  @override
  bool hitTestSelf(Offset position) =>
      ((!_route.closing && _route.placement != PanelPlacement.home) ||
          !_route.triggerRect.contains(position)) &&
      BorderRadius.circular(
        _route.currentRadius,
      ).toRRect(_liveRect).contains(position);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final data = child.parentData! as _MorphParentData;
    transform.translateByDouble(data.offset.dx, data.offset.dy, 0, 1);
  }
}
