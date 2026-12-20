import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Keeps the activity and its primary action in one reading order. Compact
/// and enlarged-text layouts scroll naturally when their intrinsic height
/// exceeds the available safe-area viewport.
class GroveFlowViewport extends StatelessWidget {
  const GroveFlowViewport({
    super.key,
    required this.body,
    this.footer,
    this.maxWidth = 540,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 12),
    this.gap = 8,
  });

  final Widget Function(BuildContext context, BoxConstraints viewport) body;
  final Widget? footer;
  final double maxWidth;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = math.min(
        maxWidth,
        math.max(0.0, bounds.maxWidth - padding.horizontal),
      );
      final height = math.max(0.0, bounds.maxHeight - padding.vertical);
      return SingleChildScrollView(
        padding: padding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: width,
              maxWidth: width,
              minHeight: height,
            ),
            child: Column(
              mainAxisAlignment: footer == null
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                body(
                  context,
                  BoxConstraints.tightFor(width: width, height: height),
                ),
                if (footer != null)
                  Padding(
                    padding: EdgeInsets.only(top: gap),
                    child: footer,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
