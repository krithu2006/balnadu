import 'package:flutter/material.dart';

class GrovePair {
  const GrovePair({
    required this.id,
    required this.name,
    required this.picture,
  });
  final String id;
  final String name;
  final String picture;
}

/// The caller supplies only currently approved and taught items.
class GroveConnectionBoard extends StatefulWidget {
  const GroveConnectionBoard({
    super.key,
    required this.pairs,
    required this.onAttempt,
    required this.selectedMessage,
    required this.correctMessage,
    required this.retryMessage,
    required this.undoLabel,
    required this.matchedDescription,
    this.reducedMotion = false,
  });

  final List<GrovePair> pairs;
  final void Function(String nameId, String pictureId, bool correct) onAttempt;
  final String selectedMessage;
  final String correctMessage;
  final String retryMessage;
  final String undoLabel;

  /// Localized description naming both endpoints of a completed connection.
  final String Function(String name, String picture) matchedDescription;
  final bool reducedMotion;

  @override
  State<GroveConnectionBoard> createState() => _GroveConnectionBoardState();
}

class _GroveConnectionBoardState extends State<GroveConnectionBoard> {
  String? selected;
  final List<String> connected = [];
  String message = '';

  @override
  void didUpdateWidget(covariant GroveConnectionBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = widget.pairs.map((pair) => pair.id).toSet();
    connected.removeWhere((id) => !ids.contains(id));
    if (!ids.contains(selected)) selected = null;
  }

  void chooseName(GrovePair pair) {
    if (connected.contains(pair.id)) return;
    setState(() {
      selected = pair.id;
      message = widget.selectedMessage;
    });
  }

  void choosePicture(GrovePair pair) {
    final name = selected;
    if (name == null || connected.contains(pair.id)) return;
    final correct = name == pair.id;
    setState(() {
      if (correct) {
        connected.add(pair.id);
        selected = null;
      }
      message = correct ? widget.correctMessage : widget.retryMessage;
    });
    widget.onAttempt(name, pair.id, correct);
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.pairs.map((pair) => pair.id).toSet().length == widget.pairs.length,
    );
    final right = widget.pairs.reversed.toList();
    final rowHeight = MediaQuery.textScalerOf(
      context,
    ).scale(64).clamp(64.0, 116.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.pairs.length * rowHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(connected.length),
                  tween: Tween(begin: 0, end: 1),
                  duration:
                      widget.reducedMotion ||
                          MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
                  builder: (context, progress, child) => CustomPaint(
                    painter: _Connections(
                      left: widget.pairs.map((pair) => pair.id).toList(),
                      right: right.map((pair) => pair.id).toList(),
                      connected: List.of(connected),
                      progress: progress,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        for (final pair in widget.pairs)
                          SizedBox(
                            height: rowHeight,
                            child: tile(
                              pair.name,
                              () => chooseName(pair),
                              semanticLabel: connected.contains(pair.id)
                                  ? widget.matchedDescription(
                                      pair.name,
                                      pair.picture,
                                    )
                                  : pair.name,
                              selected: selected == pair.id,
                              matched: connected.contains(pair.id),
                              key: ValueKey('grove-name-${pair.id}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 52),
                  Expanded(
                    child: Column(
                      children: [
                        for (final pair in right)
                          SizedBox(
                            height: rowHeight,
                            child: tile(
                              pair.picture,
                              () => choosePicture(pair),
                              semanticLabel: connected.contains(pair.id)
                                  ? widget.matchedDescription(
                                      pair.name,
                                      pair.picture,
                                    )
                                  : pair.picture,
                              matched: connected.contains(pair.id),
                              key: ValueKey('grove-picture-${pair.id}'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Semantics(liveRegion: true, child: Text(message)),
        TextButton(
          key: const ValueKey('grove-undo'),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xffffe1aa),
            disabledForegroundColor: const Color(0xffa6b5a6),
          ),
          onPressed: connected.isEmpty
              ? null
              : () => setState(() {
                  connected.removeLast();
                  selected = null;
                  message = '';
                }),
          child: Text(widget.undoLabel),
        ),
      ],
    );
  }

  Widget tile(
    String text,
    VoidCallback onPressed, {
    required Key key,
    required String semanticLabel,
    bool selected = false,
    bool matched = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Material(
      color: selected ? const Color(0xffd6ac70) : const Color(0xff375341),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: key,
        onTap: matched ? null : onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Semantics(
          label: semanticLabel,
          selected: selected,
          enabled: !matched,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Center(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xff142c21)
                        : const Color(0xfffff1d5),
                    fontWeight: FontWeight.w600,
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

class _Connections extends CustomPainter {
  const _Connections({
    required this.left,
    required this.right,
    required this.connected,
    required this.progress,
  });
  final List<String> left;
  final List<String> right;
  final List<String> connected;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (left.isEmpty) return;
    final paint = Paint()
      ..color = const Color(0xffffd38e)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final id in connected) {
      final from = left.indexOf(id);
      final to = right.indexOf(id);
      if (from < 0 || to < 0) continue;
      final start = Offset(
        size.width / 2 - 26,
        size.height * (from + .5) / left.length,
      );
      final end = Offset(
        size.width / 2 + 26,
        size.height * (to + .5) / right.length,
      );
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx + 21, start.dy, end.dx - 21, end.dy, end.dx, end.dy);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(
          0,
          metric.length * (id == connected.last ? progress : 1),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Connections old) =>
      old.progress != progress ||
      old.connected.join('|') != connected.join('|') ||
      old.left.join('|') != left.join('|') ||
      old.right.join('|') != right.join('|');
}
