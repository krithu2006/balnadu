import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

const _buttonKey = ValueKey('native_button');
const _feedbackKey = ValueKey('spring_feedback');

Widget _control({
  required VoidCallback? onTap,
  bool enabled = true,
  bool loading = false,
  double compressionScale = .97,
}) => SpringPressFeedback.builder(
  key: _feedbackKey,
  enabled: enabled,
  loading: loading,
  compressionScale: compressionScale,
  builder: (context, states) => SizedBox(
    key: _buttonKey,
    width: 240,
    height: 64,
    child: InkWell(
      statesController: states,
      onTap: onTap,
      child: const Center(child: Text('Read Story')),
    ),
  ),
);

Widget _surface(
  Widget child, {
  bool reduced = false,
  bool tickers = true,
  bool centered = true,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduced),
    child: TickerMode(
      enabled: tickers,
      child: Scaffold(body: centered ? Center(child: child) : child),
    ),
  ),
);

double _scale(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.byType(SpringPressFeedback),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .storage[0];

Future<void> _advancePress(WidgetTester tester) async {
  // Start the ticker, then advance a real frame. A single nonzero first pump
  // establishes the ticker's epoch and cannot verify touch-down latency.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('direct child rests at one and responds within the first frame', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(
      _surface(
        SpringPressFeedback(
          child: SizedBox(
            width: 240,
            height: 64,
            child: InkWell(
              onTap: () => activations++,
              child: const Center(child: Text('Read Story')),
            ),
          ),
        ),
      ),
    );
    expect(_scale(tester), 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SpringPressFeedback)),
    );
    await _advancePress(tester);
    expect(_scale(tester), lessThan(1));
    expect(_scale(tester), greaterThan(.97));
    expect(activations, 0);
    await gesture.up();
    expect(activations, 1);
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, .00001));
  });

  for (final target in [.97, .96]) {
    testWidgets(
      'held press settles at $target without moving surrounding layout',
      (tester) async {
        await tester.pumpWidget(
          _surface(_control(onTap: () {}, compressionScale: target)),
        );
        final restingBounds = tester.getRect(find.byType(SpringPressFeedback));
        final gesture = await tester.startGesture(restingBounds.center);
        await _advancePress(tester);
        final firstFrame = _scale(tester);
        await gesture.moveBy(const Offset(1, 0));
        await tester.pump(const Duration(milliseconds: 64));
        expect(_scale(tester), lessThan(firstFrame));
        await gesture.moveBy(const Offset(-1, 0));
        await tester.pumpAndSettle();
        expect(_scale(tester), closeTo(target, .00001));
        expect(tester.getRect(find.byType(SpringPressFeedback)), restingBounds);
        expect(tester.getSize(find.byKey(_buttonKey)), const Size(240, 64));
        await tester.pump(const Duration(seconds: 1));
        expect(_scale(tester), closeTo(target, .00001));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(_scale(tester), closeTo(1, .00001));
      },
    );
  }

  testWidgets('release has only a subtle overshoot and invokes once promptly', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(.97, .00001));
    await gesture.up();
    expect(
      activations,
      1,
      reason: 'Activation must not await the return spring.',
    );
    final samples = <double>[];
    await tester.pump();
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      samples.add(_scale(tester));
    }
    expect(samples, everyElement(inInclusiveRange(.9699, 1.001)));
    expect(samples.any((scale) => scale > 1), isTrue);
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, .00001));
    expect(activations, 1);
  });

  testWidgets('pointer cancellation returns to rest without activating', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    expect(_scale(tester), lessThan(1));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, .00001));
    expect(activations, 0);
  });

  testWidgets('moving beyond tap slop releases while the pointer stays down', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, .00001));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(activations, 0);
  });

  testWidgets('ancestor long press can win the arena and release compression', (
    tester,
  ) async {
    var activations = 0;
    var longPresses = 0;
    await tester.pumpWidget(
      _surface(
        GestureDetector(
          onLongPress: () => longPresses++,
          child: _control(onTap: () => activations++),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), lessThan(.98));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(longPresses, 1);
    expect(_scale(tester), closeTo(1, .00001));
    expect(activations, 0);
    await gesture.up();
    expect(activations, 0);
  });

  testWidgets(
    'scroll gesture keeps native arbitration and cancels activation',
    (tester) async {
      var activations = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _surface(
          ListView(
            controller: scroll,
            children: [
              const SizedBox(height: 100),
              Center(child: _control(onTap: () => activations++)),
              const SizedBox(height: 1600),
            ],
          ),
          centered: false,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_buttonKey)),
      );
      await _advancePress(tester);
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      expect(scroll.offset, greaterThan(0));
      await tester.pumpAndSettle();
      expect(_scale(tester), closeTo(1, .00001));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(activations, 0);
    },
  );

  testWidgets('rapid interrupted taps settle and execute exactly once each', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    for (var tap = 0; tap < 12; tap++) {
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_buttonKey)),
      );
      await _advancePress(tester);
      await gesture.up();
      expect(activations, tap + 1);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();
    expect(activations, 12);
    expect(_scale(tester), closeTo(1, .00001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('compressed visual preserves the original edge hit target', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final bounds = tester.getRect(find.byKey(_buttonKey));
    final first = await tester.startGesture(bounds.center);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(.97, .00001));
    final edge = Offset(bounds.right - 1, bounds.center.dy);
    expect(tester.getRect(find.byKey(_buttonKey)).contains(edge), isFalse);
    await first.up();
    // No animation frame has run: the next pointer still hits a compressed
    // visual, just outside its painted edge and inside the original bounds.
    final next = await tester.startGesture(edge);
    await next.up();
    await tester.pumpAndSettle();
    expect(activations, 2);
    expect(_scale(tester), closeTo(1, .00001));
  });

  testWidgets('additional fingers do not take over the primary press', (
    tester,
  ) async {
    await tester.pumpWidget(_surface(_control(onTap: () {})));
    final center = tester.getCenter(find.byKey(_buttonKey));
    final first = await tester.startGesture(center, pointer: 1);
    await _advancePress(tester);
    final second = await tester.startGesture(center, pointer: 2);
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(.97, .00001));
    await first.up();
    await tester.pumpAndSettle();
    expect(_scale(tester), closeTo(1, .00001));
    await second.moveBy(const Offset(1, 0));
    await tester.pump(const Duration(milliseconds: 64));
    expect(_scale(tester), closeTo(1, .00001));
    await second.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('right mouse is ignored and primary mouse remains native', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final center = tester.getCenter(find.byKey(_buttonKey));
    final secondary = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await _advancePress(tester);
    expect(_scale(tester), 1);
    await secondary.up();
    expect(activations, 0);
    final primary = await tester.startGesture(
      center,
      kind: PointerDeviceKind.mouse,
    );
    await _advancePress(tester);
    expect(_scale(tester), lessThan(1));
    await primary.up();
    await tester.pumpAndSettle();
    expect(activations, 1);
    expect(_scale(tester), closeTo(1, .00001));
  });

  testWidgets('disabled and loading controls retain their native contracts', (
    tester,
  ) async {
    var activations = 0;
    for (final loading in [false, true]) {
      final before = activations;
      await tester.pumpWidget(
        _surface(_control(onTap: null, enabled: false, loading: loading)),
      );
      final disabled = await tester.startGesture(
        tester.getCenter(find.byKey(_buttonKey)),
      );
      await _advancePress(tester);
      expect(_scale(tester), 1);
      await disabled.up();
      expect(activations, before);
      await tester.pumpWidget(
        _surface(
          _control(
            onTap: () => activations++,
            enabled: loading,
            loading: loading,
          ),
        ),
      );
      final activeChild = await tester.startGesture(
        tester.getCenter(find.byKey(_buttonKey)),
      );
      await _advancePress(tester);
      expect(_scale(tester), 1);
      await activeChild.up();
      expect(activations, before + 1);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('native disabled state suppresses and clears feedback by itself', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: null)));
    final disabled = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    expect(_scale(tester), 1);
    await disabled.up();
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    expect(_scale(tester), lessThan(1));
    // Only the child's callback changes. The native states controller must
    // clear compression without requiring callers to repeat its enabled state.
    await tester.pumpWidget(_surface(_control(onTap: null)));
    await tester.pump();
    expect(_scale(tester), 1);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(activations, 0);
    expect(tester.takeException(), isNull);
  });

  for (final loading in [false, true]) {
    testWidgets(
      'changing enabled/loading during press resets loading=$loading',
      (tester) async {
        var activations = 0;
        await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(_buttonKey)),
        );
        await _advancePress(tester);
        expect(_scale(tester), lessThan(1));
        await tester.pumpWidget(
          _surface(
            _control(
              onTap: () => activations++,
              enabled: loading,
              loading: loading,
            ),
          ),
        );
        expect(_scale(tester), 1);
        await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(_scale(tester), 1);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(activations, 1);
      },
    );
  }

  testWidgets('system reduced motion skips compression and preserves action', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(
      _surface(_control(onTap: () => activations++), reduced: true),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_scale(tester), 1);
    await gesture.up();
    expect(activations, 1);
    await tester.pumpAndSettle();
    expect(_scale(tester), 1);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'motion preference changes reset an active press reduced=$reduced',
      (tester) async {
        await tester.pumpWidget(_surface(_control(onTap: () {})));
        final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(_buttonKey)),
        );
        await _advancePress(tester);
        expect(_scale(tester), lessThan(1));
        await tester.pumpWidget(
          _surface(
            _control(onTap: () {}),
            reduced: reduced,
            tickers: reduced,
          ),
        );
        expect(_scale(tester), 1);
        await tester.pumpWidget(_surface(_control(onTap: () {})));
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          _scale(tester),
          1,
          reason: 'A stale held pointer must not replay.',
        );
        await gesture.up();
        await tester.pumpAndSettle();
        expect(_scale(tester), 1);
      },
    );
  }

  testWidgets(
    'inactive lifecycle clears a held press without replay on resume',
    (tester) async {
      await tester.pumpWidget(_surface(_control(onTap: () {})));
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_buttonKey)),
      );
      await _advancePress(tester);
      expect(_scale(tester), lessThan(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(_scale(tester), 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_scale(tester), 1);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keyboard activation stays native without pointer compression', (
    tester,
  ) async {
    var activations = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      _surface(
        SpringPressFeedback.builder(
          builder: (context, states) => TextButton(
            focusNode: focus,
            statesController: states,
            onPressed: () => activations++,
            child: const Text('Read Story'),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
      await tester.sendKeyDownEvent(key);
      await tester.pump(const Duration(milliseconds: 100));
      expect(_scale(tester), 1);
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
    }
    expect(activations, 2);
  });

  testWidgets('native semantics label, flags and actions remain unchanged', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    for (final enabled in [true, false]) {
      Widget nativeButton() => TextButton(
        onPressed: enabled ? () {} : null,
        child: const Text('Read Comic'),
      );
      await tester.pumpWidget(_surface(nativeButton()));
      final original = tester
          .getSemantics(find.byType(TextButton))
          .getSemanticsData();
      await tester.pumpWidget(
        _surface(SpringPressFeedback(enabled: enabled, child: nativeButton())),
      );
      final wrapped = tester
          .getSemantics(find.byType(TextButton))
          .getSemanticsData();
      expect(wrapped.label, 'Read Comic');
      expect(wrapped.flagsCollection, original.flagsCollection);
      expect(wrapped.actions, original.actions);
      expect(wrapped.flagsCollection.isButton, isTrue);
      expect(wrapped.hasAction(SemanticsAction.tap), enabled);
      expect(find.bySemanticsLabel('Read Comic'), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('spring frames reuse the child subtree', (tester) async {
    var childBuilds = 0;
    await tester.pumpWidget(
      _surface(
        SpringPressFeedback(
          child: Builder(
            builder: (context) {
              childBuilds++;
              return SizedBox(
                width: 240,
                height: 64,
                child: InkWell(onTap: () {}, child: const Text('Read Story')),
              );
            },
          ),
        ),
      ),
    );
    expect(childBuilds, 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SpringPressFeedback)),
    );
    await _advancePress(tester);
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(childBuilds, 1);
  });

  testWidgets('disposing during an active press leaves no ticker or callback', (
    tester,
  ) async {
    var activations = 0;
    await tester.pumpWidget(_surface(_control(onTap: () => activations++)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_buttonKey)),
    );
    await _advancePress(tester);
    await tester.pumpWidget(const SizedBox());
    await gesture.up();
    await tester.pump(const Duration(seconds: 1));
    expect(activations, 0);
    expect(tester.takeException(), isNull);
  });
}
