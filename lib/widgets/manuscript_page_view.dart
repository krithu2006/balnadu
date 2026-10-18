import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The ordinary PageView scroll contract with a specialized sheet compositor.
///
/// PageView fixes its sliver renderer internally. This small viewport keeps the
/// same PageController-created position, lazy full-viewport children, Scrollable
/// gesture recognition and scroll notifications. Only child paint positions and
/// paint order differ: the committed sheet remains behind the arriving sheet.
/// The owner still handles navigation, snapping, progress and page decoration.
class ManuscriptPageView extends StatelessWidget {
  const ManuscriptPageView({
    super.key,
    required this.controller,
    required this.physics,
    required this.anchor,
    required this.layered,
    required this.itemBuilder,
    required this.itemCount,
  });

  final PageController controller;
  final ScrollPhysics physics;
  final int anchor;
  final bool layered;
  final IndexedWidgetBuilder itemBuilder;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    assert(controller.viewportFraction == 1);
    return Scrollable(
      axisDirection: AxisDirection.down,
      controller: controller,
      physics: physics,
      scrollBehavior: ScrollConfiguration.of(
        context,
      ).copyWith(scrollbars: false),
      viewportBuilder: (context, position) => Viewport(
        axisDirection: AxisDirection.down,
        offset: position,
        clipBehavior: Clip.hardEdge,
        scrollCacheExtent: const ScrollCacheExtent.viewport(0),
        slivers: [
          _ManuscriptSliver(
            anchor: anchor,
            layered: layered,
            delegate: SliverChildBuilderDelegate(
              itemBuilder,
              childCount: itemCount,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManuscriptSliver extends SliverMultiBoxAdaptorWidget {
  const _ManuscriptSliver({
    required this.anchor,
    required this.layered,
    required super.delegate,
  });

  final int anchor;
  final bool layered;

  @override
  RenderSliverFillViewport createRenderObject(BuildContext context) =>
      _RenderManuscriptSliver(
        anchor,
        layered,
        childManager: context as SliverMultiBoxAdaptorElement,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderManuscriptSliver renderObject,
  ) {
    renderObject
      ..anchor = anchor
      ..layered = layered;
  }
}

/// Layout, child creation, garbage collection and page extents stay with the
/// framework's fill-viewport sliver. No image snapshots or duplicate pages are
/// involved. The same position method drives painting, hit testing and global
/// coordinate transforms, including the magnifier's artwork/text geometry.
class _RenderManuscriptSliver extends RenderSliverFillViewport {
  _RenderManuscriptSliver(
    this._anchor,
    this._layered, {
    required super.childManager,
  }) : super(allowImplicitScrolling: false);

  int _anchor;
  set anchor(int value) {
    if (_anchor == value) return;
    _anchor = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  bool _layered;
  set layered(bool value) {
    if (_layered == value) return;
    _layered = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  double childMainAxisPosition(RenderBox child) =>
      _layered && indexOf(child) == _anchor
      ? 0
      : super.childMainAxisPosition(child);

  // With the single-page physics there are at most two visible page slots.
  // Painting the anchor first makes the incoming sheet topmost in BOTH travel
  // directions; normal sliver index order puts backwards arrivals underneath.
  Iterable<RenderBox> get _paintOrder sync* {
    RenderBox? anchorChild;
    RenderBox? child = firstChild;
    while (child != null) {
      if (_layered && indexOf(child) == _anchor) {
        anchorChild = child;
        break;
      }
      child = childAfter(child);
    }
    if (anchorChild != null) yield anchorChild;
    child = firstChild;
    while (child != null) {
      if (child != anchorChild) yield child;
      child = childAfter(child);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    assert(constraints.axisDirection == AxisDirection.down);
    assert(constraints.growthDirection == GrowthDirection.forward);
    for (final child in _paintOrder) {
      final mainAxis = childMainAxisPosition(child);
      if (mainAxis < constraints.remainingPaintExtent &&
          mainAxis + paintExtentOf(child) > 0) {
        context.paintChild(
          child,
          offset + Offset(childCrossAxisPosition(child), mainAxis),
        );
      }
    }
  }

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) {
    final boxResult = BoxHitTestResult.wrap(result);
    for (final child in _paintOrder.toList().reversed) {
      if (hitTestBoxChild(
        boxResult,
        child,
        mainAxisPosition: mainAxisPosition,
        crossAxisPosition: crossAxisPosition,
      )) {
        return true;
      }
    }
    return false;
  }
}
