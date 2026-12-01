import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/avatars.dart';
import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Get.testMode = true;
  tearDown(Get.reset);

  Future<ProgressService> initialize([
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    await Get.putAsync(() => ProfileService().init());
    return Get.putAsync(() => ProgressService().init());
  }

  Map<String, dynamic> completion(String id, int score) => {
    'storyId': id,
    'storyTitle': id,
    'score': score,
    'total': 100,
    'stars': score >= 80
        ? 3
        : score >= 50
        ? 2
        : 1,
    'completedAt': '2026-09-01T10:00:00.000',
  };

  test('15 families, categories, starter set and exact 3-stage assets', () {
    expect(avatarOptions.length, 15);
    expect(avatarOptions.take(5).map((f) => f.name), [
      'cat',
      'rabbit',
      'deer',
      'elephant',
      'peacock',
    ]);
    expect(AvatarStage.values, [
      AvatarStage.curious,
      AvatarStage.growing,
      AvatarStage.wise,
    ]);
    expect(AvatarCategory.values.length, 5);
    expect(
      avatarOptions
          .where((f) => f.unlock == AvatarUnlock.starter)
          .map((f) => f.name),
      ['cat', 'rabbit', 'elephant', 'lotus', 'book'],
    );
    expect(
      avatarOptions.where((f) => f.category == AvatarCategory.special),
      isEmpty,
    );
    for (final family in avatarOptions) {
      for (final stage in AvatarStage.values) {
        expect(
          AvatarResolver.asset(family, stage),
          'assets/images/avatars/${family.name}_level_${stage.index + 1}.png',
        );
      }
    }
    for (final points in [0, 99, 100, 199, 200, 300]) {
      expect(
        AvatarResolver.stageForPoints(points),
        points < 100
            ? AvatarStage.curious
            : points < 200
            ? AvatarStage.growing
            : AvatarStage.wise,
      );
    }
  });

  test(
    'every family has a bundled WebP banner and custom photos use a neutral one',
    () async {
      final files = Directory('assets/images/avatar_banners_webp')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('_banner.webp'))
          .toList();
      expect(files.length, 16);
      for (final family in avatarOptions) {
        final path = AvatarResolver.bannerAsset(family, AvatarMode.family);
        expect(
          path,
          'assets/images/avatar_banners_webp/${family.name}_banner.webp',
        );
        expect(File(path).existsSync(), isTrue);
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
        expect(
          AvatarResolver.bannerAsset(family, AvatarMode.custom),
          'assets/images/avatar_banners_webp/custom_banner.webp',
        );
      }
    },
  );

  test(
    'all 45 final PNGs decode with alpha and a circular-safe inset',
    () async {
      expect(
        Directory('assets/images/avatars')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.png'))
            .length,
        45,
      );
      for (final family in avatarOptions) {
        for (final stage in AvatarStage.values) {
          final bytes = await rootBundle.load(
            AvatarResolver.asset(family, stage),
          );
          final codec = await ui.instantiateImageCodec(
            bytes.buffer.asUint8List(),
          );
          final frame = await codec.getNextFrame();
          expect(frame.image.width, frame.image.height);
          expect(frame.image.width, greaterThanOrEqualTo(512));
          final rgba = (await frame.image.toByteData())!.buffer.asUint8List();
          expect(rgba[3], 0); // transparent corner
          expect([
            for (var i = 3; i < rgba.length; i += 4) rgba[i],
          ], contains(255));
          frame.image.dispose();
          codec.dispose();
        }
      }
    },
  );

  test('unlock rules use persisted, non-invented Balnadu signals', () {
    const empty = AvatarProgressSnapshot(
      points: 0,
      storiesCompleted: 0,
      longestStreak: 0,
      earnedBadges: 0,
      comicsCompleted: 0,
      wordsLearned: 0,
      readingSeconds: 0,
      strongQuiz: false,
    );
    expect(
      [
        for (final family in avatarOptions)
          if (empty.unlocks(family)) family.name,
      ],
      ['cat', 'rabbit', 'elephant', 'lotus', 'book'],
    );
    const milestones = AvatarProgressSnapshot(
      points: 150,
      storiesCompleted: 2,
      longestStreak: 3,
      earnedBadges: 3,
      comicsCompleted: 1,
      wordsLearned: 5,
      readingSeconds: 900,
      strongQuiz: true,
    );
    expect(avatarOptions.every(milestones.unlocks), isTrue);
    expect(empty.unlocks(AvatarFamily.peacock), isFalse);
    expect(empty.unlocks(AvatarFamily.mountain), isFalse);
  });

  test(
    'selected family persists while global stage follows real quiz points',
    () async {
      final progress = await initialize();
      final prefs = await SharedPreferences.getInstance();
      final profiles = Get.find<ProfileService>();
      expect(progress.avatarStage, AvatarStage.curious);
      expect(progress.setAvatar('lotus'), isTrue);
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 100,
        total: 100,
      );
      expect(progress.avatarStage, AvatarStage.growing);
      expect(progress.isAvatarUnlocked(AvatarFamily.peacock), isTrue);
      expect(progress.setAvatar('peacock'), isTrue);
      expect(progress.avatarStage, AvatarStage.growing);
      expect(
        AvatarResolver.asset(progress.avatarFamily, progress.avatarStage),
        endsWith('peacock_level_2.png'),
      );
      progress.recordQuizResult(
        storyId: 'shravanabelagola',
        storyTitle: 'Shravanabelagola',
        score: 100,
        total: 100,
      );
      expect(progress.avatarStage, AvatarStage.wise);
      expect(
        AvatarResolver.asset(progress.avatarFamily, progress.avatarStage),
        endsWith('peacock_level_3.png'),
      );
      expect(
        prefs.getString(profiles.scopedKey('progress_avatar_id')),
        'peacock',
      );
      progress.reloadFromStorage();
      expect(progress.avatarFamily, AvatarFamily.peacock);
      expect(progress.avatarStage, AvatarStage.wise);
      expect(
        profiles.avatarStageFor(profiles.activeProfileId.value),
        AvatarStage.wise,
      );
    },
  );

  test(
    'locked selection is rejected; a milestone makes it selectable',
    () async {
      final progress = await initialize();
      expect(progress.setAvatar('peacock'), isFalse);
      expect(progress.avatarFamily, AvatarFamily.cat);
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 70,
        total: 100,
      );
      expect(progress.isAvatarUnlocked(AvatarFamily.peacock), isTrue);
      expect(progress.setAvatar('peacock'), isTrue);
      expect(progress.avatarFamily, AvatarFamily.peacock);
    },
  );

  test(
    'one-time evolution persists through reload and resets deliberately',
    () async {
      final progress = await initialize();
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 100,
        total: 100,
      );
      expect(progress.pendingEvolutionFrom.value, AvatarStage.curious.index);
      expect(await progress.consumeAvatarEvolution(), AvatarStage.curious);
      expect(await progress.consumeAvatarEvolution(), isNull);
      progress.reloadFromStorage();
      expect(await progress.consumeAvatarEvolution(), isNull);
      progress.recordQuizResult(
        storyId: 'shravanabelagola',
        storyTitle: 'Shravanabelagola',
        score: 100,
        total: 100,
      );
      expect(await progress.consumeAvatarEvolution(), AvatarStage.growing);
      expect(await progress.consumeAvatarEvolution(), isNull);
      await progress.resetProgress();
      expect(progress.avatarStage, AvatarStage.curious);
      expect(progress.lastCelebratedAvatarStage.value, 0);
      expect(await progress.consumeAvatarEvolution(), isNull);
    },
  );

  test(
    'reset re-locks milestones and falls back while preserving a custom photo',
    () async {
      final progress = await initialize();
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 100,
        total: 100,
      );
      expect(progress.setAvatar('peacock'), isTrue);
      await progress.resetProgress();
      expect(progress.avatarFamily, AvatarFamily.cat);
      expect(progress.isAvatarUnlocked(AvatarFamily.peacock), isFalse);
      expect(progress.isAvatarUnlocked(AvatarFamily.lotus), isTrue);
      final dir = Directory.systemTemp.createTempSync('avatar-reset-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/photo.png')..writeAsBytesSync([1, 2, 3]);
      await progress.setAvatarPhoto(photo.path);
      await progress.resetProgress();
      expect(progress.avatarMode, AvatarMode.custom);
      expect(progress.avatarPhotoPath.value, photo.path);
      expect(photo.existsSync(), isTrue);
    },
  );

  test(
    'legacy five families and old generic icon IDs migrate safely',
    () async {
      for (final id in ['cat', 'rabbit', 'deer', 'elephant', 'peacock']) {
        Get.reset();
        final progress = await initialize({'progress_avatar_id': id});
        expect(progress.avatarFamily.name, id);
      }
      for (final old in [
        'lion',
        'lotus',
        'tree',
        'sun',
        'moon',
        'book',
        'lamp',
        'mountain',
        'star',
      ]) {
        Get.reset();
        final progress = await initialize({'progress_avatar_id': old});
        expect(progress.avatarFamily, AvatarFamily.cat, reason: old);
      }
    },
  );

  test(
    'custom photo survives migration, stage changes and custom backup omission',
    () async {
      final dir = Directory.systemTemp.createTempSync('avatar-custom-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/photo.png')..writeAsBytesSync([1, 2, 3]);
      final progress = await initialize({
        'progress_avatar_id': 'moon',
        'progress_avatar_photo_path': photo.path,
        'progress_results': jsonEncode([completion('bahubali', 100)]),
      });
      expect(progress.avatarFamily, AvatarFamily.cat);
      expect(progress.avatarMode, AvatarMode.custom);
      expect(progress.avatarStage, AvatarStage.growing);
      expect(progress.exportBackupData()['avatarMode'], 'custom');
      expect(
        jsonEncode(progress.exportBackupData()),
        isNot(contains(photo.path)),
      );
      progress.reloadFromStorage();
      expect(progress.avatarPhotoPath.value, photo.path);
      expect(progress.setAvatar('rabbit'), isTrue);
      expect(progress.avatarMode, AvatarMode.family);
    },
  );

  testWidgets('My Avatar shows locked cards, filters and unlocked selection', (
    tester,
  ) async {
    final progress = await initialize();
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: ThemeData.light(),
        home: const MyAvatarScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('My Avatar'), findsOneWidget);
    expect(find.byKey(const ValueKey('collection-cat')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('collection-deer')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('collection-deer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('collection-deer')));
    await tester.pumpAndSettle();
    expect(find.text('Deer'), findsWidgets);
    expect(find.text('Unlock this avatar'), findsOneWidget);
    expect(find.text('Reach a 3-day streak to unlock.'), findsOneWidget);
    expect(find.text('Keep learning to grow your collection!'), findsOneWidget);
    expect(progress.avatarFamily, AvatarFamily.cat);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Unlock this avatar'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 650));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nature').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('collection-lotus')), findsOneWidget);
    expect(find.byKey(const ValueKey('collection-cat')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('collection-lotus')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('collection-lotus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('collection-lotus')));
    await tester.pumpAndSettle();
    expect(progress.avatarFamily, AvatarFamily.lotus);
    expect(tester.takeException(), isNull);
  });

  testWidgets('collection fits large text in light, dark and system themes', (
    tester,
  ) async {
    await initialize();
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
      for (final locale in [
        const Locale('en', 'US'),
        const Locale('hi', 'IN'),
        const Locale('kn', 'IN'),
      ]) {
        AppColors.palette = mode == ThemeMode.dark
            ? AppPalette.dark
            : AppPalette.light;
        await tester.pumpWidget(
          GetMaterialApp(
            key: UniqueKey(),
            translations: AppTranslations(),
            locale: locale,
            themeMode: mode,
            theme: ThemeData.light(),
            darkTheme: ThemeData.dark(),
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.5)),
              child: const MyAvatarScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MyAvatarScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
    AppColors.palette = AppPalette.light;
  });

  testWidgets(
    'locked sheet fits a small phone with large text in both themes',
    (tester) async {
      await initialize();
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final dark in [false, true]) {
        AppColors.palette = dark ? AppPalette.dark : AppPalette.light;
        await tester.pumpWidget(
          GetMaterialApp(
            key: UniqueKey(),
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2.5)),
              child: const MyAvatarScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('collection-deer')),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('collection-deer')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('collection-deer')));
        await tester.pumpAndSettle();
        expect(find.text('Unlock this avatar'), findsOneWidget);
        expect(find.text('Reach a 3-day streak to unlock.'), findsOneWidget);
        expect(tester.takeException(), isNull);
        final close = find.text('Got it');
        await tester.ensureVisible(close);
        await tester.tap(close);
        await tester.pumpAndSettle();
      }
      AppColors.palette = AppPalette.light;
    },
  );
}
