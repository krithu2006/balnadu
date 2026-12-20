import 'package:flutter/material.dart';

import 'grove_content.dart';

/// Forest-styled interactive matching board pairing live Tirthankara name
/// plaques with large ordinary educational animal illustrations.
/// Tap-to-tap primary interaction with smooth golden woven-thread connections,
/// undo support, accessible descriptions, and reduced-motion respect.
class GroveIllustrationMatchBoard extends StatefulWidget {
  const GroveIllustrationMatchBoard({
    super.key,
    required this.records,
    required this.languageCode,
    required this.onAttempt,
    required this.onAllMatched,
    required this.selectedPrompt,
    required this.matchedPrompt,
    required this.retryPrompt,
    required this.undoLabel,
    required this.resetLabel,
    this.reducedMotion = false,
  });

  final List<BanyanGroveRecord> records;
  final String languageCode;
  final void Function(String nameId, String pictureId, bool correct) onAttempt;
  final VoidCallback onAllMatched;
  final String selectedPrompt;
  final String matchedPrompt;
  final String retryPrompt;
  final String undoLabel;
  final String resetLabel;
  final bool reducedMotion;

  @override
  State<GroveIllustrationMatchBoard> createState() =>
      _GroveIllustrationMatchBoardState();
}

class _GroveIllustrationMatchBoardState
    extends State<GroveIllustrationMatchBoard> {
  String? _selectedNameId;
  final List<String> _connected = <String>[];
  late List<BanyanGroveRecord> _rightOrder;
  String _feedback = '';
  bool _lastWrong = false;
  String? _wrongPictureId;

  @override
  void initState() {
    super.initState();
    _rightOrder = _shuffledRight(widget.records);
  }

  @override
  void didUpdateWidget(covariant GroveIllustrationMatchBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.records.map((r) => r.id).join('|');
    final newIds = widget.records.map((r) => r.id).join('|');
    if (oldIds != newIds) {
      _rightOrder = _shuffledRight(widget.records);
      final validIds = widget.records.map((r) => r.id).toSet();
      _connected.removeWhere((id) => !validIds.contains(id));
      if (!validIds.contains(_selectedNameId)) _selectedNameId = null;
    }
  }

  List<BanyanGroveRecord> _shuffledRight(List<BanyanGroveRecord> source) {
    if (source.length < 2) return List<BanyanGroveRecord>.of(source);
    // Deterministic derangement so pictures never sit straight across from names.
    final list = List<BanyanGroveRecord>.of(source);
    final shifted = <BanyanGroveRecord>[
      list.last,
      ...list.take(list.length - 1),
    ];
    return shifted.reversed.toList();
  }

  void _selectName(BanyanGroveRecord record) {
    if (_connected.contains(record.id)) return;
    setState(() {
      _selectedNameId = record.id;
      _wrongPictureId = null;
      _lastWrong = false;
      _feedback = widget.selectedPrompt;
    });
  }

  void _selectPicture(BanyanGroveRecord record) {
    final nameId = _selectedNameId;
    if (nameId == null || _connected.contains(record.id)) return;
    final correct = nameId == record.id;
    setState(() {
      if (correct) {
        _connected.add(record.id);
        _selectedNameId = null;
        _wrongPictureId = null;
        _lastWrong = false;
        _feedback = widget.matchedPrompt;
      } else {
        _wrongPictureId = record.id;
        _lastWrong = true;
        _feedback = widget.retryPrompt;
      }
    });
    widget.onAttempt(nameId, record.id, correct);
    if (correct && _connected.length == widget.records.length) {
      widget.onAllMatched();
    }
  }

  void _undo() {
    if (_connected.isEmpty) return;
    setState(() {
      _connected.removeLast();
      _selectedNameId = null;
      _wrongPictureId = null;
      _lastWrong = false;
      _feedback = '';
    });
  }

  void _reset() {
    setState(() {
      _connected.clear();
      _selectedNameId = null;
      _wrongPictureId = null;
      _lastWrong = false;
      _feedback = '';
      _rightOrder = _shuffledRight(widget.records);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        widget.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final rowHeight = (92.0 * textScale.clamp(1.0, 1.45)).clamp(86.0, 134.0);
    final totalHeight = widget.records.length * rowHeight;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (112 * dpr).round().clamp(160, 384);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: totalHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Animated golden woven threads painted between matched anchors.
              IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_connected.join('|')),
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  builder: (_, progress, _) => CustomPaint(
                    painter: _ThreadPainter(
                      leftIds: widget.records.map((r) => r.id).toList(),
                      rightIds: _rightOrder.map((r) => r.id).toList(),
                      connectedIds: List<String>.of(_connected),
                      progress: progress,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    flex: 12,
                    child: Column(
                      children: [
                        for (final record in widget.records)
                          SizedBox(
                            height: rowHeight,
                            child: _NamePlaque(
                              key: ValueKey('match-name-${record.id}'),
                              record: record,
                              languageCode: widget.languageCode,
                              selected: _selectedNameId == record.id,
                              matched: _connected.contains(record.id),
                              reduceMotion: reduce,
                              onTap: () => _selectName(record),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                  Expanded(
                    flex: 10,
                    child: Column(
                      children: [
                        for (final record in _rightOrder)
                          SizedBox(
                            height: rowHeight,
                            child: _AnimalChoiceCard(
                              key: ValueKey('match-pic-${record.id}'),
                              record: record,
                              languageCode: widget.languageCode,
                              cacheWidth: cacheW,
                              matched: _connected.contains(record.id),
                              wrong: _wrongPictureId == record.id,
                              waiting: _selectedNameId != null,
                              reduceMotion: reduce,
                              onTap: () => _selectPicture(record),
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
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 180),
          child: Semantics(
            key: ValueKey('$_feedback|$_lastWrong'),
            liveRegion: true,
            child: _feedback.isEmpty
                ? const SizedBox(height: 20)
                : Text(
                    _feedback,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _lastWrong
                          ? const Color(0xffffd89e)
                          : const Color(0xffe8f6dd),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              key: const ValueKey('match-undo'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffffe2ad),
                disabledForegroundColor: const Color(0x88d4c8aa),
                minimumSize: const Size(48, 48),
              ),
              onPressed: _connected.isEmpty ? null : _undo,
              icon: const Icon(Icons.undo_rounded, size: 19),
              label: Text(widget.undoLabel),
            ),
            TextButton.icon(
              key: const ValueKey('match-reset'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffffe2ad),
                disabledForegroundColor: const Color(0x88d4c8aa),
                minimumSize: const Size(48, 48),
              ),
              onPressed: _connected.isEmpty ? null : _reset,
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: Text(widget.resetLabel),
            ),
          ],
        ),
      ],
    );
  }
}

class _NamePlaque extends StatelessWidget {
  const _NamePlaque({
    super.key,
    required this.record,
    required this.languageCode,
    required this.selected,
    required this.matched,
    required this.reduceMotion,
    required this.onTap,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool selected;
  final bool matched;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = groveText(record.shortName, languageCode);
    final bg = matched
        ? const Color(0xd930553e)
        : selected
        ? const Color(0xffeec175)
        : const Color(0xe0223d2f);
    final border = matched
        ? const Color(0xffffd88e)
        : selected
        ? const Color(0xfffff0c8)
        : const Color(0x88d8b06c);
    final fg = selected ? const Color(0xff182e21) : const Color(0xfffff3d8);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Semantics(
        label: matched
            ? '$name (${groveText(record.lanchhana, languageCode)})'
            : name,
        button: !matched,
        selected: selected,
        enabled: !matched,
        child: ExcludeSemantics(
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: matched ? null : onTap,
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: border,
                    width: selected || matched ? 2 : 1.1,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? const Color(0xff182e21)
                            : const Color(0x40ffd38e),
                      ),
                      alignment: Alignment.center,
                      child: matched
                          ? const Icon(
                              Icons.check_rounded,
                              size: 15,
                              color: Color(0xffffe2a0),
                            )
                          : Text(
                              '${record.sequence}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xffffe6b2),
                              ),
                            ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: fg,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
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
    );
  }
}

class _AnimalChoiceCard extends StatelessWidget {
  const _AnimalChoiceCard({
    super.key,
    required this.record,
    required this.languageCode,
    required this.cacheWidth,
    required this.matched,
    required this.wrong,
    required this.waiting,
    required this.reduceMotion,
    required this.onTap,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final int cacheWidth;
  final bool matched;
  final bool wrong;
  final bool waiting;
  final bool reduceMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = groveText(record.lanchhana, languageCode);
    final border = matched
        ? const Color(0xffffd88e)
        : wrong
        ? const Color(0xffe09d62)
        : waiting
        ? const Color(0xcce8c78a)
        : const Color(0x88b5905a);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Semantics(
        label: label,
        button: !matched,
        enabled: !matched,
        child: ExcludeSemantics(
          child: Material(
            color: const Color(0xfffaf0d9),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: matched ? null : onTap,
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: border,
                    width: matched || wrong || waiting ? 2 : 1.1,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Image.asset(
                        record.assetPath,
                        cacheWidth: cacheWidth,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.park_outlined,
                          color: Color(0xff5b402a),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: const Color(0xff233428),
                          fontWeight: FontWeight.w700,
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
    );
  }
}

class _ThreadPainter extends CustomPainter {
  const _ThreadPainter({
    required this.leftIds,
    required this.rightIds,
    required this.connectedIds,
    required this.progress,
  });

  final List<String> leftIds;
  final List<String> rightIds;
  final List<String> connectedIds;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (leftIds.isEmpty || connectedIds.isEmpty) return;
    final glowPaint = Paint()
      ..color = const Color(0x55ffcf7c)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final corePaint = Paint()
      ..color = const Color(0xffffdc96)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = const Color(0xffffefc8);

    // Bridge gap between flex 12 (left) and flex 10 (right) with 40dp spacer.
    final contentWidth = size.width - 40;
    final leftEdge = contentWidth * (12 / 22);
    final rightEdge = leftEdge + 40;

    for (final id in connectedIds) {
      final from = leftIds.indexOf(id);
      final to = rightIds.indexOf(id);
      if (from < 0 || to < 0) continue;
      final start = Offset(leftEdge - 2, size.height * (from + 0.5) / leftIds.length);
      final end = Offset(rightEdge + 2, size.height * (to + 0.5) / rightIds.length);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(
          start.dx + 22,
          start.dy,
          end.dx - 22,
          end.dy,
          end.dx,
          end.dy,
        );
      final metric = path.computeMetrics().first;
      final t = id == connectedIds.last ? progress : 1.0;
      final drawn = metric.extractPath(0, metric.length * t);
      canvas.drawPath(drawn, glowPaint);
      canvas.drawPath(drawn, corePaint);
      canvas.drawCircle(start, 3.8, dotPaint);
      if (t >= 0.96) canvas.drawCircle(end, 3.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThreadPainter old) =>
      old.progress != progress ||
      old.connectedIds.join('|') != connectedIds.join('|') ||
      old.leftIds.join('|') != leftIds.join('|') ||
      old.rightIds.join('|') != rightIds.join('|');
}
