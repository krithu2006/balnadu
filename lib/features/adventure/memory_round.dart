import 'dart:async';
import 'package:flutter/material.dart';
import '../../utils/request_accepted_haptic.dart';

/// Physical card IDs survive permutations. Each consecutive pair shares art.
mixin MemoryRound<T extends StatefulWidget> on State<T>, TickerProvider {
  int get pairs;
  void completionChanged(bool value);
  late List<int> _ids = List.generate(pairs * 2, (i) => i);
  List<int>? _target;
  List<int> get deck => [for (final id in _ids) id ~/ 2];
  final solved = <int>{};
  final open = <int>[];
  bool preview = true;
  bool verbal = false;
  bool get complete => solved.length == pairs;
  bool get shuffling => _target != null;
  Timer? _settle;
  late final _motion =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 440),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && shuffling) setState(_commit);
      });

  void _commit() {
    _ids = _target!;
    _target = null;
  }

  void start() {
    if (!preview || shuffling) return;
    requestAcceptedLightHaptic();
    final next = [..._ids]..shuffle();
    if (next.indexed.every((e) => e.$1 ~/ 2 == e.$2 ~/ 2)) {
      next.add(next.removeAt(0));
    }
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    setState(() {
      preview = false;
      _target = next;
      if (reduced) _commit();
    });
    if (!reduced) _motion.forward(from: 0);
  }

  void restart() {
    _settle?.cancel();
    _motion.stop();
    setState(() {
      _target = null;
      _ids = List.generate(pairs * 2, (i) => i);
      preview = true;
      solved.clear();
      open.clear();
    });
    completionChanged(false);
  }

  void turn(int slot) {
    if (preview ||
        shuffling ||
        open.length >= 2 ||
        open.contains(slot) ||
        solved.contains(deck[slot])) {
      return;
    }
    requestAcceptedLightHaptic();
    setState(() {
      open.add(slot);
      if (open.length < 2) return;
      if (deck[open.first] == deck[slot]) {
        solved.add(deck[slot]);
        open.clear();
      } else {
        _settle = Timer(const Duration(milliseconds: 780), () {
          if (mounted) setState(open.clear);
        });
      }
    });
    if (complete) completionChanged(true);
  }

  Widget cardGrid(
    int columns,
    double width,
    double height,
    double gap,
    Widget Function(int, int) card,
  ) {
    final children = [
      for (final (slot, kind) in deck.indexed)
        SizedBox(width: width, height: height, child: card(slot, kind)),
    ];
    return AnimatedBuilder(
      animation: _motion,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(
          ((_motion.value * 440 - 120) / 320).clamp(0.0, 1.0),
        );
        Offset position(int i) => Offset(
          (i % columns) * (width + gap),
          (i ~/ columns) * (height + gap),
        );
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (i, id) in _ids.indexed)
              Transform.translate(
                key: ValueKey('piece_$id'),
                offset: shuffling
                    ? (position(_target!.indexOf(id)) - position(i)) * t
                    : Offset.zero,
                child: children[i],
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _settle?.cancel();
    _motion.dispose();
    super.dispose();
  }
}
