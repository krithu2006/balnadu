// Production-layout probe for the floating-header audit, with synthetic PIN data.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

class _MemorySecrets implements ParentSecretStore {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final name in ['setup', 'unlock', 'forgot']) {
    testWidgets('PIN $name fits 320dp with 1.4 text scale', (tester) async {
      final theme = await initialize();
      Get.delete<ParentService>(force: true);
      final parent = Get.put(
        await ParentService(secretStore: _MemorySecrets()).init(),
      );
      await parent.configurePin(
        pin: '1234',
        question: 'A private recovery question?',
        answer: 'test',
      );
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          locale: LanguageService.english,
          translations: AppTranslations(),
          theme: theme.themeData,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: switch (name) {
            'setup' => const PinSetupScreen(),
            'unlock' => PinUnlockScreen(onUnlocked: () {}),
            _ => const ForgotPinScreen(),
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
