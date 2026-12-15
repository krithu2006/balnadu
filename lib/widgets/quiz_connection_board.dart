import 'package:flutter/material.dart';

typedef QuizPairLink = ({GlobalKey left, GlobalKey right, Color color});

/// The connectors only paint in the gap. Narrow boards use the same
/// numbered badges without drawing across text or illustrations.
class QuizConnectionBoard extends StatefulWidget {
  const QuizConnectionBoard({
    super.key,
    required this.left,
    required this.right,
    required this.links,
    required this.revision,
  });

  final List<Widget> left, right;
  final List<QuizPairLink> links;
  final String revision;

  @override
  State<QuizConnectionBoard> createState() => _QuizConnectionBoardState();
}

class _QuizConnectionBoardState extends State<QuizConnectionBoard> {
  final board = GlobalKey();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      if (constraints.maxWidth < 320 || scale > 1.3) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...widget.left,
            const Divider(height: 20),
            ...widget.right,
          ],
        );
      }

      final reduced =
          MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context);
      const gutter = 22.0;

      return Stack(
        key: board,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: widget.left)),
              const SizedBox(width: gutter),
              Expanded(child: Column(children: widget.right)),
            ],
          ),
          if (widget.links.isNotEmpty)
            Positioned(
              top: 0,
              bottom: 0,
              left: (constraints.maxWidth - gutter) / 2,
              width: gutter,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(widget.revision),
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0, end: 1),
                    builder: (context, progress, child) => CustomPaint(
                      painter: _Connections(board, widget.links, progress),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Connections extends CustomPainter {
  const _Connections(this.board, this.links, this.progress);
  final GlobalKey board;
  final List<QuizPairLink> links;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final ancestor = board.currentContext?.findRenderObject();
    if (ancestor is! RenderBox) return;
    double? middle(GlobalKey key) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return null;
      return box
          .localToGlobal(Offset(0, box.size.height / 2), ancestor: ancestor)
          .dy;
    }

    final pen = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final link in links) {
      final source = middle(link.left);
      final target = middle(link.right);
      if (source == null || target == null) continue;
      final path = Path()
        ..moveTo(1, source)
        ..cubicTo(
          size.width * .58,
          source,
          size.width * .42,
          target,
          size.width - 1,
          target,
        );
      final track = path.computeMetrics().first;
      pen.color = link.color;
      canvas.drawPath(track.extractPath(0, track.length * progress), pen);
    }
  }

  @override
  bool shouldRepaint(_Connections oldDelegate) => true;
}
