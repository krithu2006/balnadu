import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/avatars.dart';
import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/avatar_family_chooser.dart';
import 'package:jain_stories_app/widgets/profile_avatar.dart';
import 'package:jain_stories_app/widgets/profile_sections.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Get.testMode = true;
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(Get.reset);

  Future<ProgressService> initialize([
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    await Get.putAsync(() => ProfileService().init());
    return Get.putAsync(() => ProgressService().init());
  }

  List<Map<String, dynamic>> completions(int count) => [
    for (var i = 0; i < count; i++)
      {
        'storyId': 'story_$i',
        'storyTitle': 'Story $i',
        'score': 50,
        'total': 100,
        'stars': 2,
        'completedAt': '2026-09-01T10:00:00.000',
      },
  ];

  test('five families, three stages, exact resolver paths and boundaries', () {
    expect(avatarOptions.map((f) => f.name), [
      'cat',
      'rabbit',
      'deer',
      'elephant',
      'peacock',
    ]);
    expect(AvatarStage.values.length, 3);
    for (final family in avatarOptions) {
      for (final stage in AvatarStage.values) {
        expect(
          AvatarResolver.asset(family, stage),
          'assets/images/avatars/${family.name}_level_${stage.index + 1}.png',
        );
      }
    }
    for (final count in [-1, 0, 1, 2, 3, 100]) {
      expect(
        AvatarResolver.stageForStories(count),
        count < 1
            ? AvatarStage.beginner
            : count < 3
            ? AvatarStage.growing
            : AvatarStage.achiever,
      );
    }
  });

  test('all fifteen bundled PNGs decode, are square, and have alpha', () async {
    expect(
      Directory('assets/images/avatars')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .length,
      15,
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
        expect(rgba[3], 0);
        expect([
          for (var i = 3; i < rgba.length; i += 4) rgba[i],
        ], contains(255));
        frame.image.dispose();
        codec.dispose();
      }
    }
  });

  test(
    'legacy preset migrates, every family persists and profiles stay isolated',
    () async {
      final progress = await initialize({'progress_avatar_id': 'moon'});
      final profiles = Get.find<ProfileService>();
      expect(progress.avatarFamily, AvatarFamily.cat);
      expect(profiles.activeProfile.avatarFamily, AvatarFamily.cat);
      final prefs = await SharedPreferences.getInstance();
      for (final family in avatarOptions) {
        progress.setAvatar(family.name);
        await Future<void>.delayed(Duration.zero);
        expect(
          prefs.getString(profiles.scopedKey('progress_avatar_id')),
          family.name,
        );
        progress.reloadFromStorage();
        expect(progress.avatarFamily, family);
        final registry =
            jsonDecode(prefs.getString('local_child_profiles_v1')!) as List;
        expect(registry.first['avatarId'], family.name);
        expect(registry.first['avatarMode'], 'family');
      }
      final first = profiles.activeProfileId.value;
      await profiles.createProfile(name: 'Second', avatarId: 'rabbit');
      expect(progress.avatarFamily, AvatarFamily.rabbit);
      await profiles.switchProfile(first);
      expect(progress.avatarFamily, AvatarFamily.peacock);
    },
  );

  test(
    'legacy custom photo survives migration, reload and evolution',
    () async {
      final dir = Directory.systemTemp.createTempSync('balnadu-avatar-test-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final photo = File('${dir.path}/photo.png')..writeAsBytesSync([1, 2, 3]);
      final progress = await initialize({
        'progress_avatar_id': 'lotus',
        'progress_avatar_photo_path': photo.path,
      });
      final profiles = Get.find<ProfileService>();
      final prefs = await SharedPreferences.getInstance();
      expect(progress.avatarMode, AvatarMode.custom);
      expect(profiles.activeProfile.avatarPhotoPath, photo.path);
      await prefs.setString(
        profiles.scopedKey('progress_results'),
        jsonEncode(completions(3)),
      );
      progress.reloadFromStorage();
      expect(progress.avatarStage, AvatarStage.achiever);
      expect(progress.avatarPhotoPath.value, photo.path);
      expect(photo.existsSync(), isTrue);
      progress.setAvatar('deer');
      await Future<void>.delayed(Duration.zero);
      progress.reloadFromStorage();
      expect(progress.avatarMode, AvatarMode.family);
      expect(progress.avatarFamily, AvatarFamily.deer);
      expect(progress.avatarStage, AvatarStage.achiever);
      expect(profiles.activeProfile.avatarPhotoPath, isEmpty);
    },
  );

  test('gallery upload persists and reset preserves family identity', () async {
    final progress = await initialize();
    final dir = Directory.systemTemp.createTempSync('balnadu-photo-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final photo = File('${dir.path}/photo.png')..writeAsBytesSync([1, 2, 3]);
    progress.setAvatar('elephant');
    await progress.setAvatarPhoto(photo.path);
    progress.reloadFromStorage();
    expect(progress.avatarMode, AvatarMode.custom);
    expect(progress.avatarPhotoPath.value, photo.path);
    await progress.resetProgress();
    expect(progress.avatarPhotoPath.value, photo.path);
    expect(progress.avatarFamily, AvatarFamily.elephant);
  });

  testWidgets('Profile evolves without reselection; sheet replaces old grid', (
    tester,
  ) async {
    await runZonedGuarded(
      () async {
        final progress = await initialize({
          'profile_switch_hint_seen_v1': true,
          'progress_earned_badges': ['first_story'],
        });
        Get.put(GlossaryService());
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            home: const SizedBox.shrink(),
          ),
        );
        await Get.putAsync(() => LanguageService().init());
        await tester.pump();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        // Optional local font for human-review captures; ordinary tests use
        // Flutter's deterministic test font and need no external files.
        const reviewFont = String.fromEnvironment('AVATAR_REVIEW_FONT');
        if (reviewFont.isNotEmpty) {
          await tester.runAsync(() async {
            final loader = FontLoader('AvatarReview')
              ..addFont(
                File(reviewFont).readAsBytes().then(ByteData.sublistView),
              );
            await loader.load();
          });
        }
        final capture = GlobalKey();
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            theme: ThemeData(fontFamily: 'AvatarReview'),
            builder: (context, child) =>
                RepaintBoundary(key: capture, child: child!),
            home: const Scaffold(body: ProfileTab()),
          ),
        );
        progress.setAvatar('cat');
        Future<void> screenshot(String name) async {
          await tester.runAsync(() async {
            for (final img in tester.widgetList<Image>(find.byType(Image))) {
              await precacheImage(
                img.image,
                tester.element(find.byType(ProfileTab)),
              );
            }
          });
          await tester.pumpAndSettle();
          await tester.runAsync(() async {
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final dir = Directory('artifacts/avatar-review')
              ..createSync(recursive: true);
            File(
              '${dir.path}/$name.png',
            ).writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }

        for (var i = 0; i < 3; i++) {
          for (
            var story = progress.storiesCompleted;
            story < [0, 1, 3][i];
            story++
          ) {
            progress.recordQuizResult(
              storyId: 'story_$story',
              storyTitle: 'Story $story',
              score: 50,
              total: 100,
            );
          }
          await tester.pumpAndSettle();
          final avatar = tester.widget<ProfileAvatar>(
            find.byType(ProfileAvatar).first,
          );
          expect(avatar.stage, AvatarStage.values[i]);
          expect(avatar.avatarId, 'cat');
          expect(progress.avatarFamily, AvatarFamily.cat);
          await screenshot('profile-stage-${i + 1}');
        }
        tester
            .widget<ProfileOverview>(find.byType(ProfileOverview))
            .onEditAvatar();
        await tester.pumpAndSettle();
        expect(find.byType(AvatarFamilyChooser), findsOneWidget);
        expect(find.byKey(const ValueKey('avatar-family-cat')), findsOneWidget);
        expect(find.byIcon(Icons.pets_rounded), findsNothing);
        expect(find.text('Your avatar grows as you learn'), findsOneWidget);
        await screenshot('chooser');
        await tester.tap(find.byKey(const ValueKey('avatar-family-rabbit')));
        await tester.pumpAndSettle();
        expect(progress.avatarFamily, AvatarFamily.rabbit);
        expect(find.byType(AvatarFamilyChooser), findsNothing);
        expect(tester.takeException(), isNull);
      },
      (error, stack) {
        if (!error.toString().contains(
          'GoogleFonts.config.allowRuntimeFetching is false',
        )) {
          Error.throwWithStackTrace(error, stack);
        }
      },
    );
  });

  testWidgets(
    'chooser fits narrow phones, large text, all locales and themes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final dark in [false, true]) {
        AppColors.palette = dark ? AppPalette.dark : AppPalette.light;
        for (final locale in [
          const Locale('en', 'US'),
          const Locale('hi', 'IN'),
          const Locale('kn', 'IN'),
        ]) {
          for (final scale in [1.0, 2.0, 3.0]) {
            AvatarFamily? picked;
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpWidget(
              GetMaterialApp(
                key: UniqueKey(),
                translations: AppTranslations(),
                locale: locale,
                theme: dark ? ThemeData.dark() : ThemeData.light(),
                home: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                  child: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: AvatarFamilyChooser(
                        selected: AvatarFamily.cat,
                        stage: AvatarStage.growing,
                        onSelected: (f) => picked = f,
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(ProfileAvatar), findsNWidgets(5));
            for (final avatar in tester.widgetList<ProfileAvatar>(
              find.byType(ProfileAvatar),
            )) {
              expect(avatar.stage, AvatarStage.growing);
            }
            await tester.tap(find.byKey(const ValueKey('avatar-family-cat')));
            expect(
              picked,
              AvatarFamily.cat,
              reason: '$locale dark=$dark scale=$scale',
            );
            expect(tester.takeException(), isNull);
          }
        }
      }
      AppColors.palette = AppPalette.light;
    },
  );
}
