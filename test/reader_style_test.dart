import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);
  test(
    'default, both persisted styles, backup migration, restore and reset',
    () async {
      await initialize();
      await Get.find<LanguageService>().init();
      final settings = Get.find<SettingsService>();
      expect(settings.readerStyle.value, ReaderStyle.pageFlip);
      for (final style in [
        ReaderStyle.verticalFlow,
        ReaderStyle.pageFlip,
        ReaderStyle.verticalFlow,
      ]) {
        settings.setReaderStyle(style);
        final reloaded = await SettingsService().init();
        expect(reloaded.readerStyle.value, style);
        reloaded.onClose();
      }
      final backup = BackupService().createBackup();
      expect(backup['data']['preferences']['readerStyle'], 'verticalFlow');
      settings.setReaderStyle(ReaderStyle.pageFlip);
      await BackupService().restore(
        BackupService.decodeAndValidate(jsonEncode(backup)),
      );
      expect(settings.readerStyle.value, ReaderStyle.verticalFlow);
      await Get.find<ProgressService>().resetProgress();
      settings.reloadFromStorage();
      expect(settings.readerStyle.value, ReaderStyle.verticalFlow);
      backup['data']['preferences'].remove('readerStyle');
      expect(
        BackupService.decodeAndValidate(
          jsonEncode(backup),
        ).preferences['readerStyle'],
        'pageFlip',
      );
      backup['data']['preferences']['readerStyle'] = 'invalid';
      expect(
        () => BackupService.decodeAndValidate(jsonEncode(backup)),
        throwsFormatException,
      );
    },
  );

  for (final locale in ['en', 'hi', 'kn']) {
    testWidgets('settings selector renders and persists in $locale at 320dp', (
      tester,
    ) async {
      final theme = await initialize();
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: Locale(locale),
          theme: theme.themeData,
          home: SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings_reader_style')));
      await tester.pumpAndSettle();
      expect(find.text('reader_style_pageFlip_hint'.tr), findsOneWidget);
      expect(find.text('reader_style_verticalFlow_hint'.tr), findsOneWidget);
      expect(
        'reader_style_verticalFlow'.tr,
        isNot('reader_style_verticalFlow'),
      );
      await tester.tap(find.byKey(const ValueKey('reader_style_verticalFlow')));
      await tester.pumpAndSettle();
      expect(
        Get.find<SettingsService>().readerStyle.value,
        ReaderStyle.verticalFlow,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
