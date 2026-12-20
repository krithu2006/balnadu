import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'grove_atmosphere.dart';
import 'grove_content.dart';

/// Kept by the regional screen so leaving and reopening cannot repeat a board.
class GroveMatchSession {
  GroveMatchSession({Random? random}) : _random = random ?? Random();

  final Random _random;
  List<String> _previousLeft = [];
  List<String> _previousRight = [];
  List<String> _previousSubset = [];
  bool _reverseNext = false;

  (List<BanyanGroveRecord>, List<BanyanGroveRecord>, bool) next(
    List<BanyanGroveRecord> taught,
  ) {
    final pool = [...taught]..shuffle(_random);
    final left = pool.take(3).toList();
    final subset = left.map((record) => record.id).toList()..sort();
    if (pool.length > left.length && listEquals(subset, _previousSubset)) {
      left[left.length - 1] = pool[left.length];
    }
    final right = [...left]..shuffle(_random);
    if (right.length > 1) {
      // Keep diagonal answers out, including on a two-item review.
      for (var i = 0; i < right.length; i++) {
        if (left[i].id == right[i].id) {
          final j = (i + 1) % right.length;
          final displaced = right[i];
          right[i] = right[j];
          right[j] = displaced;
        }
      }
      if (listEquals(_previousLeft, left.map((r) => r.id).toList()) &&
          listEquals(_previousRight, right.map((r) => r.id).toList())) {
        final firstLeft = left[0];
        left[0] = left[1];
        left[1] = firstLeft;
        final firstRight = right[0];
        right[0] = right[1];
        right[1] = firstRight;
      }
    }
    _previousLeft = left.map((r) => r.id).toList();
    _previousRight = right.map((r) => r.id).toList();
    _previousSubset = [..._previousLeft]..sort();
    final reverse = _reverseNext;
    _reverseNext = !_reverseNext;
    return (left, right, reverse);
  }
}

/// "Weave the Grove" — premium interactive matching puzzle pairing carved
/// teak-wood Tirthankara name plaques with large sunlit ordinary animal
/// illustrations via glowing golden silk threads.
///
/// Supports BOTH direct finger drag-to-connect (live preview thread tracking
/// the pointer) AND tap-to-tap interaction for full accessibility.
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
    this.session,
    this.rowBudget,
    this.reverseSelectedPrompt,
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
  final GroveMatchSession? session;
  final double? rowBudget;
  final String? reverseSelectedPrompt;

  @override
  State<GroveIllustrationMatchBoard> createState() =>
      _GroveIllustrationMatchBoardState();
}

class _GroveIllustrationMatchBoardState
    extends State<GroveIllustrationMatchBoard> {
  final GlobalKey _boardKey = GlobalKey();
  String? _selectedNameId;
  String? _draggingNameId;
  Offset? _dragPointer;
  final List<String> _connected = <String>[];
  late final _session = widget.session ?? GroveMatchSession();
  late List<BanyanGroveRecord> _leftOrder;
  late List<BanyanGroveRecord> _rightOrder;
  late bool _reverse;
  String get _prompt => _reverse
      ? widget.reverseSelectedPrompt ?? widget.selectedPrompt
      : widget.selectedPrompt;
  String _feedback = '';
  bool _lastWrong = false;
  String? _wrongPictureId;

  @override
  void initState() {
    super.initState();
    _newArrangement();
  }

  void _newArrangement() {
    final (left, right, reverse) = _session.next(widget.records);
    _leftOrder = left;
    _rightOrder = right;
    _reverse = reverse;
  }

  void _selectName(BanyanGroveRecord record) {
    if (_connected.contains(record.id)) return;
    setState(() {
      _selectedNameId = record.id;
      _wrongPictureId = null;
      _lastWrong = false;
      _feedback = _prompt;
    });
  }

  void _resolvePair(String nameId, BanyanGroveRecord picture) {
    if (_connected.contains(picture.id)) {
      if (_draggingNameId != null || _dragPointer != null) {
        setState(() {
          _draggingNameId = null;
          _dragPointer = null;
        });
      }
      return;
    }
    final correct = nameId == picture.id;
    setState(() {
      if (correct) {
        _connected.add(picture.id);
        _selectedNameId = null;
        _wrongPictureId = null;
        _lastWrong = false;
        _feedback = widget.matchedPrompt;
      } else {
        _wrongPictureId = picture.id;
        _lastWrong = true;
        final source = _leftOrder.firstWhere((record) => record.id == nameId);
        _feedback =
            '${widget.retryPrompt} ${groveText(source.featureHint, widget.languageCode)}';
      }
      _draggingNameId = null;
      _dragPointer = null;
    });
    widget.onAttempt(
      _reverse ? picture.id : nameId,
      _reverse ? nameId : picture.id,
      correct,
    );
    if (correct && _connected.length == _leftOrder.length) {
      widget.onAllMatched();
    }
  }

  void _selectPicture(BanyanGroveRecord picture) {
    final nameId = _selectedNameId;
    if (nameId == null) return;
    _resolvePair(nameId, picture);
  }

  void _handleDragStart(BanyanGroveRecord record, Offset globalPos) {
    if (_connected.contains(record.id)) return;
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    setState(() {
      _selectedNameId = record.id;
      _draggingNameId = record.id;
      _dragPointer = box.globalToLocal(globalPos);
      _wrongPictureId = null;
      _lastWrong = false;
    });
  }

  void _handleDragUpdate(Offset globalPos) {
    if (_draggingNameId == null) return;
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    setState(() => _dragPointer = box.globalToLocal(globalPos));
  }

  static const double _kGap = 30.0;
  static const int _kLeftFlex = 14;
  static const int _kRightFlex = 10;
  static const double _kEyeletSize = 14.0;
  int get _leftFlex => _reverse ? _kRightFlex : _kLeftFlex;
  int get _rightFlex => _reverse ? _kLeftFlex : _kRightFlex;

  void _handleDragEnd(double rowHeight, double boardWidth) {
    final nameId = _draggingNameId;
    final ptr = _dragPointer;
    if (nameId == null || ptr == null || _rightOrder.isEmpty) {
      setState(() {
        _draggingNameId = null;
        _dragPointer = null;
      });
      return;
    }
    final rightStart =
        (boardWidth - _kGap) * (_leftFlex / (_leftFlex + _rightFlex)) +
        _kGap * 0.7;
    if (ptr.dx >= rightStart &&
        ptr.dy >= 0 &&
        ptr.dy < rowHeight * _rightOrder.length) {
      final idx = (ptr.dy / rowHeight).floor().clamp(0, _rightOrder.length - 1);
      _resolvePair(nameId, _rightOrder[idx]);
    } else {
      setState(() {
        _draggingNameId = null;
        _dragPointer = null;
        _feedback = _prompt;
      });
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
      _draggingNameId = null;
      _dragPointer = null;
      _wrongPictureId = null;
      _lastWrong = false;
      _feedback = '';
      _newArrangement();
    });
  }

  Widget _tile(
    BanyanGroveRecord record,
    bool left,
    int cacheWidth,
    bool reduce,
  ) {
    final isName = left != _reverse;
    final matched = _connected.contains(record.id);
    final selected = left && _selectedNameId == record.id;
    void select() => left ? _selectName(record) : _selectPicture(record);
    return isName
        ? _TeakNamePlaque(
            key: ValueKey('match-name-${record.id}'),
            record: record,
            languageCode: widget.languageCode,
            selected: selected || (!left && _wrongPictureId == record.id),
            matched: matched,
            reduceMotion: reduce,
            reverse: _reverse,
            onTap: select,
          )
        : _SunlitAnimalPeg(
            key: ValueKey('match-pic-${record.id}'),
            record: record,
            languageCode: widget.languageCode,
            cacheWidth: cacheWidth,
            matched: matched,
            wrong: !left && _wrongPictureId == record.id,
            waiting: selected || (!left && _selectedNameId != null),
            reduceMotion: reduce,
            reverse: _reverse,
            onTap: select,
          );
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        widget.reducedMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final fallback = (104.0 * textScale.clamp(1.0, 1.65)).clamp(96.0, 172.0);
    final rowHeight = widget.rowBudget == null || _leftOrder.isEmpty
        ? fallback
        : (widget.rowBudget! / _leftOrder.length).clamp(68.0, 178.0);
    final totalHeight = _leftOrder.length * rowHeight;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheW = (132 * dpr).round().clamp(200, 420);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, bounds) => SizedBox(
            key: _boardKey,
            height: totalHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Settled glowing golden silk threads + active drag preview thread
                IgnorePointer(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_connected.join('|')),
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 440),
                    curve: Curves.easeOutCubic,
                    builder: (_, progress, _) => CustomPaint(
                      painter: _SilkThreadPainter(
                        leftFraction: _leftFlex / (_leftFlex + _rightFlex),
                        leftIds: _leftOrder.map((r) => r.id).toList(),
                        rightIds: _rightOrder.map((r) => r.id).toList(),
                        connectedIds: List<String>.of(_connected),
                        progress: progress,
                        draggingNameId: _draggingNameId,
                        dragPointer: _dragPointer,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    // Left column: Carved teak-wood name plaques with brass eyelets
                    Expanded(
                      flex: _leftFlex,
                      child: Column(
                        children: [
                          for (final record in _leftOrder)
                            SizedBox(
                              height: rowHeight,
                              child: GestureDetector(
                                onPanStart: _connected.contains(record.id)
                                    ? null
                                    : (d) => _handleDragStart(
                                        record,
                                        d.globalPosition,
                                      ),
                                onPanUpdate: _connected.contains(record.id)
                                    ? null
                                    : (d) =>
                                          _handleDragUpdate(d.globalPosition),
                                onPanEnd: _connected.contains(record.id)
                                    ? null
                                    : (_) => _handleDragEnd(
                                        rowHeight,
                                        bounds.maxWidth,
                                      ),
                                onPanCancel: _connected.contains(record.id)
                                    ? null
                                    : () => setState(() {
                                        _draggingNameId = null;
                                        _dragPointer = null;
                                      }),
                                child: _tile(record, true, cacheW, reduce),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _kGap),
                    // Right column: Open sunlit botanical portraits with brass eyelets
                    Expanded(
                      flex: _rightFlex,
                      child: Column(
                        children: [
                          for (final record in _rightOrder)
                            SizedBox(
                              height: rowHeight,
                              child: _tile(record, false, cacheW, reduce),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: (rowHeight < 85 ? 46 : 58) * textScale.clamp(1.0, 2.0),
          child: Center(
            child: SingleChildScrollView(
              child: AnimatedSwitcher(
                duration: reduce
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                child: Semantics(
                  key: ValueKey('$_feedback|$_lastWrong'),
                  liveRegion: true,
                  child: _feedback.isEmpty
                      ? const SizedBox(height: 22)
                      : Text(
                          _feedback,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: _lastWrong
                                    ? const Color(0xffffd89e)
                                    : const Color(0xffe6f7dc),
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                shadows: const [
                                  Shadow(color: Colors.black87, blurRadius: 8),
                                ],
                              ),
                        ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Wrap(
          spacing: 14,
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              key: const ValueKey('match-undo'),
              style: TextButton.styleFrom(
                foregroundColor: groveGoldBright,
                disabledForegroundColor: grovePaper.withValues(alpha: 0.35),
                minimumSize: const Size(48, 48),
              ),
              onPressed: _connected.isEmpty ? null : _undo,
              icon: const Icon(Icons.undo_rounded, size: 19),
              label: Text(widget.undoLabel),
            ),
            TextButton.icon(
              key: const ValueKey('match-reset'),
              style: TextButton.styleFrom(
                foregroundColor: groveGoldBright,
                disabledForegroundColor: grovePaper.withValues(alpha: 0.35),
                minimumSize: const Size(48, 48),
              ),
              onPressed: _leftOrder.length < 2 ? null : _reset,
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: Text(widget.resetLabel),
            ),
          ],
        ),
      ],
    );
  }
}

class _TeakNamePlaque extends StatelessWidget {
  const _TeakNamePlaque({
    super.key,
    required this.record,
    required this.languageCode,
    required this.selected,
    required this.matched,
    required this.reduceMotion,
    required this.onTap,
    required this.reverse,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool selected;
  final bool matched;
  final bool reduceMotion;
  final VoidCallback onTap;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final name = groveText(record.shortName, languageCode);
    final rimColor = matched
        ? groveGoldBright
        : selected
        ? const Color(0xfffff2cf)
        : grovePaper.withValues(alpha: 0.42);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Semantics(
        label: matched
            ? '$name (${groveText(record.lanchhana, languageCode)})'
            : name,
        button: !matched,
        selected: selected,
        enabled: !matched,
        onTap: matched ? null : onTap,
        child: ExcludeSemantics(
          child: Row(
            textDirection: reverse ? TextDirection.rtl : TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    onTap: matched ? null : onTap,
                    borderRadius: BorderRadius.circular(24),
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: matched
                              ? const [Color(0xc8255a41), Color(0xba18402e)]
                              : selected
                              ? const [Color(0xd23b633c), Color(0xc827462c)]
                              : const [Color(0x9e163425), Color(0x8e0f251b)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: rimColor,
                          width: selected || matched ? 2.1 : 1.15,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: selected
                                ? const Color(0x70ffd680)
                                : const Color(0x4006160d),
                            blurRadius: selected ? 16 : 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: matched
                                  ? groveGold.withValues(alpha: 0.25)
                                  : groveInk.withValues(alpha: 0.45),
                              border: Border.all(
                                color: groveGold.withValues(alpha: 0.72),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: matched
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 13,
                                    color: groveGoldBright,
                                  )
                                : Text(
                                    '${record.sequence}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: groveGoldBright,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    fontSize: 12.2,
                                    color: grovePaper,
                                    fontWeight: FontWeight.w700,
                                    height: 1.18,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Burnished brass eyelet pin seated flush on inner right edge
              Center(child: _BrassEyelet(lit: selected || matched)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SunlitAnimalPeg extends StatelessWidget {
  const _SunlitAnimalPeg({
    super.key,
    required this.record,
    required this.languageCode,
    required this.cacheWidth,
    required this.matched,
    required this.wrong,
    required this.waiting,
    required this.reduceMotion,
    required this.onTap,
    required this.reverse,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final int cacheWidth;
  final bool matched;
  final bool wrong;
  final bool waiting;
  final bool reduceMotion;
  final VoidCallback onTap;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final label = groveText(record.lanchhana, languageCode);
    final ringColor = matched
        ? groveGoldBright
        : wrong
        ? const Color(0xffe0924d)
        : waiting
        ? groveGold
        : groveGold.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Semantics(
        label: label,
        button: !matched,
        enabled: !matched,
        onTap: matched ? null : onTap,
        child: ExcludeSemantics(
          child: Row(
            textDirection: reverse ? TextDirection.rtl : TextDirection.ltr,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Burnished brass eyelet pin seated flush on inner left edge
              Center(child: _BrassEyelet(lit: matched)),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    onTap: matched ? null : onTap,
                    borderRadius: BorderRadius.circular(28),
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      decoration: BoxDecoration(
                        // Frameless sunlit morning mist bloom directly over the forest
                        gradient: RadialGradient(
                          colors: [
                            const Color(
                              0xfffffaee,
                            ).withValues(alpha: matched ? 0.78 : 0.62),
                            const Color(
                              0xfff1e4c6,
                            ).withValues(alpha: matched ? 0.34 : 0.22),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.64, 1.0],
                          radius: 0.96,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: (matched || wrong || waiting)
                            ? Border.all(
                                color: ringColor.withValues(alpha: 0.75),
                                width: 1.4,
                              )
                            : null,
                      ),
                      padding: const EdgeInsets.fromLTRB(6, 5, 6, 4),
                      child: Column(
                        children: [
                          Expanded(
                            child: Image.asset(
                              record.assetPath,
                              cacheWidth: cacheWidth,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.park_outlined,
                                color: groveInk,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xb8102a1d),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: grovePaper,
                                    fontSize: 12,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _BrassEyelet extends StatelessWidget {
  const _BrassEyelet({required this.lit});
  final bool lit;

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: lit
            ? const [Color(0xfffff2c6), Color(0xffe0a344)]
            : const [Color(0xffc99855), Color(0xff6b441f)],
      ),
      border: Border.all(color: groveTeak, width: 1.3),
      boxShadow: lit
          ? const [BoxShadow(color: Color(0x99ffcf70), blurRadius: 8)]
          : const [BoxShadow(color: Colors.black54, blurRadius: 3)],
    ),
  );
}

class _SilkThreadPainter extends CustomPainter {
  const _SilkThreadPainter({
    required this.leftFraction,
    required this.leftIds,
    required this.rightIds,
    required this.connectedIds,
    required this.progress,
    this.draggingNameId,
    this.dragPointer,
  });

  final double leftFraction;
  final List<String> leftIds;
  final List<String> rightIds;
  final List<String> connectedIds;
  final double progress;
  final String? draggingNameId;
  final Offset? dragPointer;

  @override
  void paint(Canvas canvas, Size size) {
    if (leftIds.isEmpty) return;
    final contentWidth = size.width - _GroveIllustrationMatchBoardState._kGap;
    final leftEdge = contentWidth * leftFraction;
    final leftX = leftEdge - _GroveIllustrationMatchBoardState._kEyeletSize / 2;
    final rightX =
        leftEdge +
        _GroveIllustrationMatchBoardState._kGap +
        _GroveIllustrationMatchBoardState._kEyeletSize / 2;

    final glowPaint = Paint()
      ..color = const Color(0x55ffd27c)
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final corePaint = Paint()
      ..color = groveGoldBright
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final knotPaint = Paint()..color = const Color(0xfffff4d6);

    for (final id in connectedIds) {
      final from = leftIds.indexOf(id);
      final to = rightIds.indexOf(id);
      if (from < 0 || to < 0) continue;
      final start = Offset(leftX, size.height * (from + 0.5) / leftIds.length);
      final end = Offset(rightX, size.height * (to + 0.5) / rightIds.length);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx + 24, start.dy, end.dx - 24, end.dy, end.dx, end.dy);
      final metric = path.computeMetrics().first;
      final t = id == connectedIds.last ? progress : 1.0;
      final drawn = metric.extractPath(0, metric.length * t);
      canvas.drawPath(drawn, glowPaint);
      canvas.drawPath(drawn, corePaint);
      canvas.drawCircle(start, 3.6, knotPaint);
      if (t >= 0.96) canvas.drawCircle(end, 3.6, knotPaint);
    }

    // Live drag preview thread following the child's fingertip
    final dragId = draggingNameId;
    final ptr = dragPointer;
    if (dragId != null && ptr != null) {
      final from = leftIds.indexOf(dragId);
      if (from >= 0) {
        final start = Offset(
          leftX,
          size.height * (from + 0.5) / leftIds.length,
        );
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(
            (start.dx + ptr.dx) / 2,
            (start.dy + ptr.dy) / 2 - 14,
            ptr.dx,
            ptr.dy,
          );
        canvas.drawPath(path, glowPaint);
        canvas.drawPath(path, corePaint);
        canvas.drawCircle(ptr, 5.5, knotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SilkThreadPainter old) =>
      old.progress != progress ||
      old.leftFraction != leftFraction ||
      old.connectedIds.join('|') != connectedIds.join('|') ||
      old.leftIds.join('|') != leftIds.join('|') ||
      old.rightIds.join('|') != rightIds.join('|') ||
      old.draggingNameId != draggingNameId ||
      old.dragPointer != dragPointer;
}
