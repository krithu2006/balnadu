import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

class _MemorySecretStore implements ParentSecretStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

Future<ParentService> _services() async {
  SharedPreferences.setMockInitialValues({});
  Get.testMode = true;
  Get.reset();
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => AppThemeService().init());
  return Get.putAsync(
    () => ParentService(secretStore: _MemorySecretStore()).init(),
  );
}

Widget _app(Widget home) => GetMaterialApp(
  translations: AppTranslations(),
  locale: LanguageService.english,
  home: home,
);

Future<void> _enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(find.byKey(ValueKey('pin_key_$digit')));
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 180));
}

void main() {
  tearDown(Get.reset);

  testWidgets('recovery setup keeps Back and title fixed while form scrolls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _services();
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: const SecurityQuestionSetupScreen(pin: '1234', enableLock: false),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.byKey(const ValueKey('recovery_setup_header_title'));
    final back = find.byKey(const ValueKey('recovery_setup_back_button'));
    final titleBounds = tester.getRect(title);
    final backBounds = tester.getRect(back);
    expect(titleBounds.overlaps(backBounds), isFalse);
    final initialSize = tester.widget<Text>(title).style!.fontSize!;
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(scroll.maxScrollExtent, greaterThan(150));
    for (final offset in [50.0, 150.0, scroll.maxScrollExtent, 0.0]) {
      scroll.jumpTo(offset);
      await tester.pump();
      if (offset == 0) {
        expect(tester.getRect(title), titleBounds);
      } else if (offset >= 104) {
        expect(tester.getRect(title).left, greaterThan(backBounds.right));
      } else {
        expect(
          tester.widget<Text>(title).style!.fontSize!,
          lessThan(initialSize),
        );
      }
      expect(tester.getRect(back), backBounds);
    }
    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pump();
    expect(
      tester.getRect(find.byKey(const ValueKey('save_recovery_button'))).bottom,
      lessThanOrEqualTo(600),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass keypad setup stores PIN and recovery answer securely', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final parent = await _services();

    await tester.pumpWidget(
      _app(PinSetupScreen(enableLock: true, onFinished: () {})),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pin_dot_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('pin_key_1')), findsOneWidget);

    await _enterPin(tester, '1234');
    expect(find.text('Confirm your PIN'), findsOneWidget);
    await _enterPin(tester, '1234');
    await tester.pumpAndSettle();

    expect(find.text('Set a recovery question'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('recovery_answer_field')),
      'Blue Lotus',
    );
    await tester.tap(find.byKey(const ValueKey('save_recovery_button')));
    await tester.pumpAndSettle();

    expect(await parent.verifyPin('1234'), isTrue);
    expect(parent.verifyRecoveryAnswer(' blue   lotus '), isTrue);
    expect(parent.pinLockEnabled.value, isTrue);
  });

  testWidgets('forgot PIN soft-locks after three wrong recovery answers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final parent = await _services();
    await parent.configurePin(
      pin: '1234',
      question: 'A private question?',
      answer: 'correct',
    );

    await tester.pumpWidget(_app(const ForgotPinScreen()));
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 3; attempt++) {
      await tester.enterText(
        find.byKey(const ValueKey('forgot_pin_answer')),
        'wrong',
      );
      await tester.tap(find.byKey(const ValueKey('verify_recovery_button')));
      await tester.pump();
    }

    expect(
      find.text('Too many attempts. Try again in 30 seconds.'),
      findsOneWidget,
    );
    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('verify_recovery_button')),
    );
    expect(button.onPressed, isNull);
  });
}
