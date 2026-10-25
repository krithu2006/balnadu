import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';

Finder _key(String value) => find.byKey(ValueKey(value));

Widget _host(
  Widget child, {
  double width = 360,
  double scale = 1,
  bool reduced = false,
  TextDirection direction = TextDirection.ltr,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 800),
      textScaler: TextScaler.linear(scale),
      disableAnimations: reduced,
    ),
    child: Directionality(
      textDirection: direction,
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  ),
);

Widget _segments(
  ValueNotifier<int> value, {
  ValueChanged<int>? changed,
  List<String> labels = const ['Light', 'Dark', 'System'],
  AppPalette? palette,
}) => ValueListenableBuilder<int>(
  valueListenable: value,
  builder: (context, selected, _) => SettingsGlassSegmentedControl(
    labels: labels,
    selectedIndex: selected,
    onSelected: changed ?? (next) => value.value = next,
    keyPrefix: 'selection',
    palette: palette,
  ),
);

Widget _switch(
  ValueNotifier<bool> value, {
  ValueChanged<bool>? changed,
  bool disabled = false,
  FocusNode? focusNode,
  AppPalette? palette,
}) => Align(
  alignment: Alignment.topLeft,
  child: ValueListenableBuilder<bool>(
    valueListenable: value,
    builder: (context, selected, _) => SettingsLiquidGlassSwitch(
      value: selected,
      onChanged: disabled ? null : changed ?? (next) => value.value = next,
      switchKey: const ValueKey('native_switch'),
      keyPrefix: 'glass_switch',
      semanticLabel: 'Reader preference',
      focusNode: focusNode,
      palette: palette,
    ),
  ),
);

void main() {
  testWidgets('one capsule travels continuously and inherits rapid reversal', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    await tester.pumpWidget(_host(_segments(value)));
    final start = tester.getRect(_key('selection_capsule'));
    expect(find.byKey(const ValueKey('selection_capsule')), findsOneWidget);
    await tester.tap(_key('selection_2'));
    await tester.pump();
    expect(tester.getRect(_key('selection_capsule')), start);
    await tester.pump(const Duration(milliseconds: 60));
    final moving = tester.getRect(_key('selection_capsule'));
    expect(moving.left, greaterThan(start.left));
    expect(moving.left, lessThan(start.left + start.width * 2));
    expect(moving.size, start.size);
    await tester.tap(_key('selection_0'));
    await tester.pump();
    expect(tester.getRect(_key('selection_capsule')), moving);
    await tester.pump(const Duration(milliseconds: 8));
    // At reversal the current positive velocity continues before decelerating.
    expect(
      tester.getRect(_key('selection_capsule')).left,
      greaterThan(moving.left),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(_key('selection_capsule')), start);
    expect(value.value, 0);
  });

  testWidgets('segment callback stays controlled and emits once per tap', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    final calls = <int>[];
    await tester.pumpWidget(_host(_segments(value, changed: calls.add)));
    final start = tester.getRect(_key('selection_capsule'));
    await tester.tap(_key('selection_1'));
    await tester.pumpAndSettle();
    expect(calls, [1]);
    expect(value.value, 0);
    expect(tester.getRect(_key('selection_capsule')), start);
    value.value = 1;
    await tester.pumpAndSettle();
    expect(tester.getRect(_key('selection_capsule')).left, start.right);
    expect(calls, [1]);
  });

  testWidgets(
    'same selected segment preserves the existing callback contract',
    (tester) async {
      final value = ValueNotifier(0);
      final calls = <int>[];
      await tester.pumpWidget(_host(_segments(value, changed: calls.add)));
      await tester.tap(_key('selection_0'));
      await tester.pumpAndSettle();
      expect(calls, [0]);
    },
  );

  testWidgets('existing shared spring wrappers remain the label input layer', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    await tester.pumpWidget(_host(_segments(value)));
    expect(find.byType(SpringPressFeedback), findsNWidgets(3));
    expect(SpringPressFeedback.pressedScale, .97);
    final down = await tester.startGesture(
      tester.getCenter(_key('selection_1')),
    );
    await tester.pump(const Duration(milliseconds: 90));
    expect(value.value, 0);
    await down.up();
    await tester.pumpAndSettle();
    expect(value.value, 1);
  });

  testWidgets('reduced motion moves selection directly to the real target', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    await tester.pumpWidget(_host(_segments(value), reduced: true));
    final first = tester.getRect(_key('selection_capsule'));
    value.value = 2;
    await tester.pump();
    expect(
      tester.getRect(_key('selection_capsule')).left,
      closeTo(first.left + first.width * 2, .00001),
    );
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('theme update preserves the moving capsule presentation state', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    await tester.pumpWidget(
      _host(_segments(value, palette: AppColorTheme.signature.palette(false))),
    );
    value.value = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final moving = tester.getRect(_key('selection_capsule'));
    await tester.pumpWidget(
      _host(_segments(value, palette: AppColorTheme.signature.palette(true))),
    );
    expect(tester.getRect(_key('selection_capsule')), moving);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(_key('selection_capsule')).left,
      closeTo(tester.getRect(_key('selection_1')).left, .00001),
    );
    expect(value.value, 1);
  });

  testWidgets('midtheme labels contrast against the actual live glass fills', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    final light = AppColorTheme.signature.palette(false);
    final dark = AppColorTheme.signature.palette(true);
    final material = ValueNotifier(light);
    await tester.pumpWidget(
      _host(
        ValueListenableBuilder<AppPalette>(
          valueListenable: material,
          builder: (_, palette, _) => _segments(value, palette: palette),
        ),
      ),
    );
    final state = tester.state(find.byType(SettingsGlassSegmentedControl));
    value.value = 1;
    material.value = dark;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(
      tester.state(find.byType(SettingsGlassSegmentedControl)),
      same(state),
    );
    expect(_key('selection_capsule'), findsOneWidget);
    final track = tester.widget<Container>(_key('selection_track'));
    final trackColor = (track.decoration! as BoxDecoration).color!;
    final trackFill = Color.alphaBlend(trackColor, dark.surface);
    final capsule = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: _key('selection_capsule'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final gradient =
        (capsule.decoration as BoxDecoration).gradient! as LinearGradient;
    final backgrounds = [
      trackFill,
      for (final color in gradient.colors) Color.alphaBlend(color, trackFill),
    ];
    double contrast(Color foreground, Color background) {
      final a = foreground.computeLuminance();
      final b = background.computeLuminance();
      return a > b ? (a + .05) / (b + .05) : (b + .05) / (a + .05);
    }

    double minimumContrast(Color foreground, Iterable<Color> fills) => fills
        .map((background) => contrast(foreground, background))
        .reduce((a, b) => a < b ? a : b);

    final blackMinimum = minimumContrast(Colors.black, backgrounds);
    final whiteMinimum = minimumContrast(Colors.white, backgrounds);
    for (final label in ['Light', 'Dark', 'System']) {
      final color = tester.widget<Text>(find.text(label)).style!.color!;
      final actualMinimum = minimumContrast(color, backgrounds);
      // During a cross-theme transition the unlike track and capsule fills
      // cannot always share one foreground with 4.5 contrast everywhere.
      // Assert the best worst-case choice rather than an impossible threshold.
      expect(
        actualMinimum,
        greaterThanOrEqualTo(blackMinimum - 1e-9),
        reason: '$label must be at least as readable as black across live fills',
      );
      expect(
        actualMinimum,
        greaterThanOrEqualTo(whiteMinimum - 1e-9),
        reason: '$label must be at least as readable as white across live fills',
      );
    }
    final selectedColor = tester.widget<Text>(find.text('Dark')).style!.color!;
    final selectedCapsuleMinimum = minimumContrast(
      selectedColor,
      backgrounds.skip(1),
    );
    expect(selectedCapsuleMinimum, greaterThanOrEqualTo(4.5));
    debugPrint(
      'Live midtheme contrast: worst fill='
      '${minimumContrast(selectedColor, backgrounds).toStringAsFixed(6)}, '
      'selected capsule=${selectedCapsuleMinimum.toStringAsFixed(6)}, '
      'black minimum=${blackMinimum.toStringAsFixed(6)}, '
      'white minimum=${whiteMinimum.toStringAsFixed(6)}',
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Dark')).style!.color,
      dark.primaryAccent,
    );
    expect(
      tester.widget<Text>(find.text('Light')).style!.color,
      dark.primaryText,
    );
    expect(value.value, 1);
  });

  testWidgets(
    'segment press has no sparkle but keeps focus and shared states',
    (tester) async {
      final value = ValueNotifier(0);
      await tester.pumpWidget(_host(_segments(value)));
      final ink = tester.widget<InkWell>(
        find.descendant(
          of: _key('selection_1'),
          matching: find.byType(InkWell),
        ),
      );
      expect(ink.splashFactory, same(NoSplash.splashFactory));
      expect(ink.highlightColor, Colors.transparent);
      expect(
        ink.overlayColor!.resolve({WidgetState.pressed}),
        Colors.transparent,
      );
      expect(ink.overlayColor!.resolve({WidgetState.focused}), isNull);
      expect(ink.statesController, isNotNull);
      ink.focusNode!.requestFocus();
      await tester.pump();
      expect(ink.focusNode!.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(value.value, 1);
    },
  );

  testWidgets('arrow Home and End keys select once and preserve native focus', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    final calls = <int>[];
    await tester.pumpWidget(
      _host(
        _segments(
          value,
          changed: (next) {
            calls.add(next);
            value.value = next;
          },
        ),
      ),
    );
    final firstInk = find.descendant(
      of: _key('selection_0'),
      matching: find.byType(InkWell),
    );
    tester.widget<InkWell>(firstInk).focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(calls, [1]);
    expect(value.value, 1);
    expect(
      tester.getRect(_key('selection_capsule')).left,
      tester.getRect(_key('selection_1')).left,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(calls, [1, 2]);
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(calls, [1, 2, 0]);
  });

  testWidgets(
    'selected semantics and 48dp segment touch targets remain clear',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final value = ValueNotifier(1);
      await tester.pumpWidget(_host(_segments(value)));
      expect(
        tester.getSemantics(_key('selection_1')),
        isSemantics(isSelected: true, isButton: true, label: 'Dark'),
      );
      for (var index = 0; index < 3; index++) {
        expect(
          tester.getSize(_key('selection_$index')).height,
          greaterThanOrEqualTo(48),
        );
      }
      semantics.dispose();
    },
  );

  testWidgets('RTL reverses actual capsule geometry and arrow direction', (
    tester,
  ) async {
    final value = ValueNotifier(0);
    await tester.pumpWidget(
      _host(_segments(value), direction: TextDirection.rtl),
    );
    expect(
      tester.getRect(_key('selection_capsule')).left,
      tester.getRect(_key('selection_0')).left,
    );
    await tester.tap(_key('selection_2'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(_key('selection_capsule')).left,
      tester.getRect(_key('selection_2')).left,
    );
  });

  testWidgets(
    'native segmented input owns activation without duplicate labels',
    (tester) async {
      final value = ValueNotifier(0);
      final calls = <int>[];
      await tester.pumpWidget(
        _host(
          ValueListenableBuilder<int>(
            valueListenable: value,
            builder: (_, selected, _) => SettingsGlassSegmentedControl(
              labels: const ['Light', 'Dark'],
              selectedIndex: selected,
              onSelected: calls.add,
              keyPrefix: 'preview',
              inputLayer: SegmentedButton<int>(
                expandedInsets: EdgeInsets.zero,
                segments: const [
                  ButtonSegment(value: 0, label: Text('Light')),
                  ButtonSegment(value: 1, label: Text('Dark')),
                ],
                selected: {selected},
                onSelectionChanged: (selection) {
                  calls.add(selection.single);
                  value.value = selection.single;
                },
              ),
            ),
          ),
        ),
      );
      expect(find.text('Dark'), findsOneWidget);
      expect(find.byType(SpringPressFeedback), findsNothing);
      expect(find.byType(SegmentedButton<int>), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(calls, [1]);
      expect(find.byKey(const ValueKey('preview_capsule')), findsOneWidget);
    },
  );

  testWidgets(
    'switch retains one real native input and practical 60x48 target',
    (tester) async {
      final value = ValueNotifier(false);
      final calls = <bool>[];
      await tester.pumpWidget(
        _host(
          _switch(
            value,
            changed: (next) {
              calls.add(next);
              value.value = next;
            },
          ),
        ),
      );
      expect(find.byType(Switch), findsOneWidget);
      expect(
        tester.getSize(find.byType(SettingsLiquidGlassSwitch)),
        const Size(60, 48),
      );
      expect(
        tester.getSize(_key('native_switch')).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(_key('native_switch'));
      await tester.pumpAndSettle();
      expect(calls, [true]);
      expect(tester.widget<Switch>(_key('native_switch')).value, isTrue);
    },
  );

  testWidgets(
    'switch thumb moves through intermediate geometry and reverses live',
    (tester) async {
      final value = ValueNotifier(false);
      await tester.pumpWidget(_host(_switch(value)));
      final off = tester.getRect(_key('glass_switch_thumb'));
      value.value = true;
      await tester.pump();
      expect(tester.getRect(_key('glass_switch_thumb')), off);
      await tester.pump(const Duration(milliseconds: 60));
      final moving = tester.getRect(_key('glass_switch_thumb'));
      expect(moving.left, greaterThan(off.left));
      expect(moving.left, lessThan(off.left + 20));
      value.value = false;
      await tester.pump();
      expect(tester.getRect(_key('glass_switch_thumb')), moving);
      await tester.pump(const Duration(milliseconds: 8));
      expect(
        tester.getRect(_key('glass_switch_thumb')).left,
        greaterThan(moving.left),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_key('glass_switch_thumb')), off);
    },
  );

  testWidgets(
    'pressed switch stretches gently without claiming a changed value',
    (tester) async {
      final value = ValueNotifier(false);
      await tester.pumpWidget(_host(_switch(value)));
      final off = tester.getRect(_key('glass_switch_thumb'));
      final pointer = await tester.startGesture(
        tester.getCenter(_key('native_switch')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final pressed = tester.getRect(_key('glass_switch_thumb'));
      expect(pressed.width, greaterThan(off.width));
      expect(pressed.width, lessThan(off.width * 1.10));
      expect(pressed.height, lessThan(off.height));
      expect(value.value, isFalse);
      await pointer.cancel();
      await tester.pumpAndSettle();
      expect(tester.getRect(_key('glass_switch_thumb')), off);
      expect(value.value, isFalse);
    },
  );

  testWidgets(
    'async acceptance never displays a saved value before owner commits',
    (tester) async {
      final value = ValueNotifier(false);
      final save = Completer<bool>();
      final calls = <bool>[];
      await tester.pumpWidget(
        _host(
          _switch(
            value,
            changed: (next) {
              calls.add(next);
              unawaited(
                save.future.then((accepted) {
                  if (accepted) value.value = next;
                }),
              );
            },
          ),
        ),
      );
      final off = tester.getRect(_key('glass_switch_thumb'));
      await tester.tap(_key('native_switch'));
      await tester.pumpAndSettle();
      expect(calls, [true]);
      expect(tester.getRect(_key('glass_switch_thumb')), off);
      expect(tester.widget<Switch>(_key('native_switch')).value, isFalse);
      save.complete(true);
      await tester.pumpAndSettle();
      expect(tester.getRect(_key('glass_switch_thumb')).left, off.left + 20);
      expect(calls, [true]);
    },
  );

  testWidgets('rejected save stays at service value with no optimistic state', (
    tester,
  ) async {
    final value = ValueNotifier(false);
    final save = Completer<bool>();
    final calls = <bool>[];
    await tester.pumpWidget(
      _host(
        _switch(
          value,
          changed: (next) {
            calls.add(next);
            unawaited(
              save.future.then((accepted) {
                if (accepted) value.value = next;
              }),
            );
          },
        ),
      ),
    );
    final off = tester.getRect(_key('glass_switch_thumb'));
    await tester.tap(_key('native_switch'));
    save.complete(false);
    await tester.pumpAndSettle();
    expect(tester.getRect(_key('glass_switch_thumb')), off);
    expect(calls, [true]);
    expect(value.value, isFalse);
  });

  testWidgets(
    'native switch semantics include checked enabled and accessible label',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final value = ValueNotifier(false);
      await tester.pumpWidget(_host(_switch(value)));
      expect(
        tester.getSemantics(_key('native_switch')),
        isSemantics(
          hasToggledState: true,
          isToggled: false,
          isEnabled: true,
          label: 'Reader preference',
        ),
      );
      await tester.tap(_key('native_switch'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(_key('native_switch')),
        isSemantics(isToggled: true),
      );
      semantics.dispose();
    },
  );

  testWidgets('disabled switch rejects native tap drag and keyboard', (
    tester,
  ) async {
    final value = ValueNotifier(false);
    final semantics = tester.ensureSemantics();
    final focus = FocusNode();
    final calls = <bool>[];
    await tester.pumpWidget(
      _host(
        _switch(value, changed: calls.add, disabled: true, focusNode: focus),
      ),
    );
    final off = tester.getRect(_key('glass_switch_thumb'));
    expect(tester.widget<Switch>(_key('native_switch')).onChanged, isNull);
    expect(
      tester.getSemantics(_key('native_switch')),
      isSemantics(isEnabled: false),
    );
    await tester.tap(_key('native_switch'));
    await tester.drag(_key('native_switch'), const Offset(42, 0));
    focus.requestFocus();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(tester.getRect(_key('glass_switch_thumb')), off);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
    focus.dispose();
  });

  testWidgets(
    'native keyboard Space changes once without a custom action owner',
    (tester) async {
      final value = ValueNotifier(false);
      final focus = FocusNode();
      final calls = <bool>[];
      await tester.pumpWidget(
        _host(
          _switch(
            value,
            focusNode: focus,
            changed: (next) {
              calls.add(next);
              value.value = next;
            },
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(calls, [true]);
      expect(value.value, isTrue);
      await tester.pumpWidget(const SizedBox());
      focus.dispose();
    },
  );

  testWidgets(
    'native horizontal drag changes once and thumb settles to owner',
    (tester) async {
      final value = ValueNotifier(false);
      final calls = <bool>[];
      await tester.pumpWidget(
        _host(
          _switch(
            value,
            changed: (next) {
              calls.add(next);
              value.value = next;
            },
          ),
        ),
      );
      final off = tester.getRect(_key('glass_switch_thumb'));
      await tester.drag(_key('native_switch'), const Offset(45, 0));
      await tester.pumpAndSettle();
      expect(calls, [true]);
      expect(tester.getRect(_key('glass_switch_thumb')).left, off.left + 20);
    },
  );

  testWidgets(
    'switch theme colors start at live material while thumb keeps moving',
    (tester) async {
      final value = ValueNotifier(false);
      await tester.pumpWidget(
        _host(_switch(value, palette: AppColorTheme.signature.palette(false))),
      );
      value.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final moving = tester.getRect(_key('glass_switch_thumb'));
      final trackBefore = tester.widget<DecoratedBox>(
        _key('glass_switch_track'),
      );
      final oldGradient =
          (trackBefore.decoration as BoxDecoration).gradient! as LinearGradient;
      await tester.pumpWidget(
        _host(_switch(value, palette: AppColorTheme.signature.palette(true))),
      );
      expect(tester.getRect(_key('glass_switch_thumb')), moving);
      final trackAtStart = tester.widget<DecoratedBox>(
        _key('glass_switch_track'),
      );
      final startGradient =
          (trackAtStart.decoration as BoxDecoration).gradient!
              as LinearGradient;
      expect(startGradient.colors, oldGradient.colors);
      await tester.pump(const Duration(milliseconds: 80));
      final trackMiddle = tester.widget<DecoratedBox>(
        _key('glass_switch_track'),
      );
      final middleGradient =
          (trackMiddle.decoration as BoxDecoration).gradient! as LinearGradient;
      expect(middleGradient.colors, isNot(oldGradient.colors));
      await tester.pumpAndSettle();
      expect(value.value, isTrue);
      expect(tester.getRect(_key('glass_switch_thumb')).left, 27);
    },
  );

  testWidgets('vertical scrolling cancels press and does not toggle switch', (
    tester,
  ) async {
    final value = ValueNotifier(false);
    final calls = <bool>[];
    await tester.pumpWidget(
      _host(
        ListView(
          children: [
            _switch(value, changed: calls.add),
            const SizedBox(height: 1600),
          ],
        ),
      ),
    );
    await tester.drag(_key('native_switch'), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(value.value, isFalse);
  });

  testWidgets(
    'reduced motion switch jumps to controlled state without stretch',
    (tester) async {
      final value = ValueNotifier(false);
      await tester.pumpWidget(_host(_switch(value), reduced: true));
      final off = tester.getRect(_key('glass_switch_thumb'));
      value.value = true;
      await tester.pump();
      expect(tester.getRect(_key('glass_switch_thumb')).left, off.left + 20);
      final pointer = await tester.startGesture(
        tester.getCenter(_key('native_switch')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getRect(_key('glass_switch_thumb')).size, off.size);
      await pointer.cancel();
      await tester.pumpAndSettle();
    },
  );

  for (final dark in [false, true]) {
    for (final palette in AppColorTheme.values) {
      testWidgets(
        '${palette.name} ${dark ? 'dark' : 'light'} controls use local authored palette',
        (tester) async {
          final selection = ValueNotifier(0);
          final enabled = ValueNotifier(false);
          await tester.pumpWidget(
            _host(
              Column(
                children: [
                  _segments(selection, palette: palette.palette(dark)),
                  _switch(enabled, palette: palette.palette(dark)),
                ],
              ),
            ),
          );
          await tester.tap(_key('selection_1'));
          await tester.tap(_key('native_switch'));
          await tester.pumpAndSettle();
          expect(selection.value, 1);
          expect(enabled.value, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final width in [280.0, 320.0, 760.0]) {
    for (final labels in [
      ['Small', 'Medium', 'Large'],
      ['ಚಿಕ್ಕದು', 'ಮಧ್ಯಮ', 'ದೊಡ್ಡದು'],
      ['छोटा', 'मध्यम', 'बड़ा'],
    ]) {
      testWidgets(
        '${labels.first} labels fit ${width.toInt()}dp at text scale 2',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final value = ValueNotifier(0);
          await tester.pumpWidget(
            _host(_segments(value, labels: labels), width: width, scale: 2),
          );
          await tester.tap(_key('selection_2'));
          await tester.pumpAndSettle();
          expect(value.value, 2);
          expect(tester.takeException(), isNull);
          final capsule = tester.getRect(_key('selection_capsule'));
          final segment = tester.getRect(_key('selection_2'));
          expect(capsule, segment);
        },
      );
    }
  }

  testWidgets(
    'disposing live selection and press springs leaves no pending ticker',
    (tester) async {
      final selection = ValueNotifier(0);
      final enabled = ValueNotifier(false);
      await tester.pumpWidget(
        _host(Column(children: [_segments(selection), _switch(enabled)])),
      );
      selection.value = 2;
      enabled.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
