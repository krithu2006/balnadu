import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/models/story_progress.dart';
import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/share_image_cache_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

class _MemorySecrets implements ParentSecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

class _Services {
  final ProgressService progress;
  final SettingsService settings;
  final AppThemeService theme;
  final LanguageService language;
  final ParentService parent;
  final _MemorySecrets secrets;
  const _Services(
    this.progress,
    this.settings,
    this.theme,
    this.language,
    this.parent,
    this.secrets,
  );
}

Future<_Services> _initialize() async {
  SharedPreferences.setMockInitialValues({});
  Get.reset();
  Get.testMode = true;
  final profiles = await Get.putAsync(() => ProfileService().init());
  final language = await Get.putAsync(() => LanguageService().init());
  final settings = await Get.putAsync(() => SettingsService().init());
  final progress = await Get.putAsync(() => ProgressService().init());
  final theme = await Get.putAsync(() => AppThemeService().init());
  final secrets = _MemorySecrets();
  final parent = await Get.putAsync(
    () => ParentService(secretStore: secrets).init(),
  );
  expect(profiles.activeProfileId.value, isNotEmpty);
  return _Services(progress, settings, theme, language, parent, secrets);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test(
    'protected export stages only the authorized child and cleans up',
    () async {
      final services = await _initialize();
      final profiles = Get.find<ProfileService>();
      services.progress.setChildName('First child');
      await profiles.createProfile(name: 'Second child', avatarId: 'cat');
      await services.parent.setPin('8641');
      services.parent.endDashboardSession();
      final temporary = await Directory.systemTemp.createTemp('balnadu_test_');
      addTearDown(() => temporary.delete(recursive: true));
      final backup = BackupService();
      var handoffs = 0;
      Future<void> share(File file) async {
        handoffs++;
        final data = await file.readAsString();
        expect(
          BackupService.decodeAndValidate(data).progress['childName'],
          'Second child',
        );
        for (final excluded in [
          'First child',
          '"8641"',
          'profileIds',
          'avatarPhotoPath',
          'parent_pin',
          'cloud_sync',
          'inbox',
        ]) {
          expect(data, isNot(contains(excluded)));
        }
      }

      await expectLater(
        backup.shareActiveBackup(
          temporaryDirectory: () async => temporary,
          share: share,
          callerIsCurrent: () => true,
        ),
        throwsStateError,
      );
      expect(handoffs, 0);
      expect(await temporary.list().isEmpty, isTrue);
      expect(await services.parent.verifyPin('8641'), isTrue);
      await backup.shareActiveBackup(
        temporaryDirectory: () async => temporary,
        share: share,
        callerIsCurrent: () => true,
      );
      expect(handoffs, 1);
      expect(await temporary.list().isEmpty, isTrue);
    },
  );

  test(
    'a superseded export never hands off another child or leaves a file',
    () async {
      await _initialize();
      final profiles = Get.find<ProfileService>();
      final original = profiles.activeProfileId.value;
      await profiles.createProfile(name: 'Second child', avatarId: 'cat');
      final temporary = await Directory.systemTemp.createTemp('balnadu_test_');
      addTearDown(() => temporary.delete(recursive: true));
      final getDirectory = Completer<Directory>();
      final reachedDirectory = Completer<void>();
      final exporting = BackupService().shareActiveBackup(
        temporaryDirectory: () {
          reachedDirectory.complete();
          return getDirectory.future;
        },
        callerIsCurrent: () => true,
        share: (_) async => fail('a stale export was handed to the OS'),
      );
      await reachedDirectory.future;
      await profiles.switchProfile(original);
      getDirectory.complete(temporary);
      await exporting;
      expect(await temporary.list().isEmpty, isTrue);
    },
  );

  test(
    'cancelled or failed share releases the private staging directory',
    () async {
      await _initialize();
      final temporary = await Directory.systemTemp.createTemp('balnadu_test_');
      addTearDown(() => temporary.delete(recursive: true));
      await expectLater(
        BackupService().shareActiveBackup(
          temporaryDirectory: () async => temporary,
          callerIsCurrent: () => true,
          share: (file) async {
            expect(await file.exists(), isTrue);
            throw const FileSystemException('Share failed');
          },
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(await temporary.list().isEmpty, isTrue);
    },
  );

  test(
    'avatar selection, stage and unlocks restore from real progress',
    () async {
      final services = await _initialize();
      final progress = services.progress;
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 100,
        total: 100,
      );
      expect(progress.setAvatar('peacock'), isTrue);
      final document = BackupService().createBackup();
      final avatarData = document['data']['progress'];
      expect(avatarData['avatarId'], 'peacock');
      expect(avatarData['avatarMode'], 'family');
      expect(jsonEncode(document), isNot(contains('avatarPhotoPath')));
      await progress.resetProgress();
      expect(progress.avatarFamily, AvatarFamily.cat);
      await BackupService().restore(
        BackupService.decodeAndValidate(jsonEncode(document)),
      );
      expect(progress.avatarFamily, AvatarFamily.peacock);
      expect(progress.avatarStage, AvatarStage.growing);
      expect(progress.isAvatarUnlocked(AvatarFamily.peacock), isTrue);

      // A pre-collection backup has no avatarMode marker. Its "lotus" was a
      // generic preset icon, not the new Lotus family.
      final old = jsonDecode(jsonEncode(document)) as Map<String, dynamic>;
      final oldProgress = old['data']['progress'] as Map<String, dynamic>;
      oldProgress['avatarId'] = 'lotus';
      oldProgress.remove('avatarMode');
      oldProgress.remove('lastCelebratedAvatarStage');
      final validated = BackupService.decodeAndValidate(jsonEncode(old));
      await BackupService().restore(validated);
      expect(progress.avatarFamily, AvatarFamily.cat);
    },
  );

  test(
    'export, reset and import round-trip real progress and preferences',
    () async {
      final services = await _initialize();
      await services.parent.configurePin(
        pin: '4826',
        question: 'Favourite tree?',
        answer: 'Secret Banyan Answer',
      );
      final prefs = await SharedPreferences.getInstance();
      final profileKey = Get.find<ProfileService>().scopedKey;
      final result = StoryProgress(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 7,
        total: 10,
        stars: 2,
        completedAt: DateTime.utc(2026, 9, 20),
      );
      await prefs.setString(
        profileKey('progress_results'),
        jsonEncode([result.toJson()]),
      );
      await prefs.setStringList(profileKey('progress_earned_badges'), [
        'first_story',
      ]);
      await prefs.setStringList(profileKey('progress_pinned_badges'), [
        'first_story',
      ]);
      services.progress.reloadFromStorage();

      services.progress.saveReaderPosition('bahubali', 7);
      services.progress.saveComicPosition('shravanabelagola', 4);
      services.progress.recordAppOpened();
      services.progress.currentStreak.value = 3;
      services.progress.longestStreak.value = 6;
      services.progress.addReadingTime(
        const Duration(minutes: 4),
        storyId: 'bahubali',
        kind: ReadingTimeKind.story,
      );
      services.progress.totalReadingSeconds.value = 1840;
      services.progress.todayReadingSeconds.value = 240;
      services.progress.readingSecondsByStory['bahubali'] = 1500;
      services.progress.storyReadingSecondsByStory['bahubali'] = 1000;
      services.progress.comicReadingSecondsByStory['shravanabelagola'] = 500;
      services.progress.comicsCompleted.value = 2;
      services.progress.comicPagesTurned.value = 31;
      services.progress.perfectScoreCount.value = 1;
      services.progress.earnedBadgeIds.add('streak_3');
      services.progress.badgeEarnedAt['first_story'] =
          '2026-09-20T00:00:00.000Z';
      services.progress.pinnedBadgeIds.assignAll(['first_story']);
      services.progress.languagesCompleted.addAll(['en', 'hi']);
      services.progress.comicLanguagesCompleted.add('kn');
      services.progress.languageReadCounts['kn'] = 3;
      services.progress.wordsLearned.add('Ahimsa');
      final today = DateTime.now();
      final todayKey =
          '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}';
      services.progress.openedDates.add(todayKey);
      services.progress.readingDates.add(todayKey);
      services.progress.earlyBirdAchieved.value = true;

      services.settings.setTextSize(ReaderTextSize.large);
      services.settings.setLineSpacing(LineSpacing.relaxed);
      services.settings.setDyslexiaFriendlyFont(true);
      services.settings.setDailyReminderEnabled(true);
      services.settings.setDailyReminderTime(hour: 18, minute: 35);
      services.settings.setBadgeNotificationsEnabled(true);
      services.theme.setMode(AppThemeMode.dark);
      services.theme.setColorTheme(AppColorTheme.ocean);
      services.language.setLanguage(LanguageService.kannada);

      final service = BackupService();
      final document = service.createBackup();
      expect(document['app'], 'Balnadu');
      expect(document['backupVersion'], 1);
      expect(document['appVersion'], '1.0.0');
      expect(document['data']['progress']['readerPositions']['bahubali'], 7);
      expect(
        document['data']['progress']['comicPositions']['shravanabelagola'],
        4,
      );
      expect(document['data']['preferences']['textSize'], 'large');
      expect(document['data']['theme']['colorTheme'], 'ocean');
      expect(document['data']['language'], 'kn');
      final encoded = jsonEncode(document);
      expect(encoded, isNot(contains('4826')));
      expect(encoded, isNot(contains('Secret Banyan Answer')));
      expect(encoded, isNot(contains('parent_pin')));
      expect(encoded, isNot(contains('avatarPhotoPath')));

      final validated = BackupService.decodeAndValidate(encoded);
      await services.progress.resetProgress();
      expect(services.progress.readerPosition('bahubali'), 0);
      expect(services.progress.all, isEmpty);
      expect(services.progress.currentStreak.value, 0);
      expect(services.progress.totalReadingSeconds.value, 0);
      expect(services.settings.textSize.value, ReaderTextSize.large);
      expect(services.settings.lineSpacing.value, LineSpacing.relaxed);
      expect(services.theme.mode.value, AppThemeMode.light);
      expect(services.theme.colorTheme.value, AppColorTheme.ocean);
      expect(await services.parent.verifyPin('4826'), isTrue);
      expect(services.parent.hasRecoveryQuestion, isTrue);
      services.progress.saveReaderPosition('bahubali', 2);
      services.settings.setTextSize(ReaderTextSize.small);
      services.settings.setLineSpacing(LineSpacing.compact);
      services.theme.setMode(AppThemeMode.light);
      services.theme.setColorTheme(AppColorTheme.ruby);
      services.language.setLanguage(LanguageService.english);
      await service.restore(validated);

      expect(services.progress.readerPosition('bahubali'), 7);
      expect(services.progress.comicPosition('shravanabelagola'), 4);
      expect(services.progress.all.single.score, 7);
      expect(services.progress.currentStreak.value, 3);
      expect(services.progress.longestStreak.value, 6);
      expect(services.progress.totalReadingSeconds.value, 1840);
      expect(services.progress.readingSecondsFor('bahubali'), 1500);
      expect(services.progress.storyReadingSecondsFor('bahubali'), 1000);
      expect(services.progress.comicReadingSecondsFor('shravanabelagola'), 500);
      expect(services.progress.comicsCompleted.value, 2);
      expect(services.progress.comicPagesTurned.value, 31);
      expect(services.progress.pinnedBadgeIds, ['first_story']);
      expect(
        services.progress.badgeEarnedAt['first_story'],
        '2026-09-20T00:00:00.000Z',
      );
      expect(services.progress.wordsLearned, contains('Ahimsa'));
      expect(services.progress.languageReadCounts['kn'], 3);
      expect(services.settings.textSize.value, ReaderTextSize.large);
      expect(services.settings.lineSpacing.value, LineSpacing.relaxed);
      expect(services.settings.dyslexiaFriendlyFont.value, isTrue);
      expect(services.settings.dailyReminderEnabled.value, isTrue);
      expect(services.settings.dailyReminderHour.value, 18);
      expect(services.settings.dailyReminderMinute.value, 35);
      expect(services.settings.badgeNotificationsEnabled.value, isTrue);
      expect(services.theme.mode.value, AppThemeMode.light);
      expect(services.theme.colorTheme.value, AppColorTheme.ocean);
      expect(services.language.currentLocale.value, LanguageService.kannada);
      expect(await services.parent.verifyPin('4826'), isTrue);
      expect(services.parent.hasRecoveryQuestion, isTrue);
      expect(services.secrets.values.values, contains('secret banyan answer'));
    },
  );

  test(
    'malformed, wrong-app, unsupported and corrupt backups are rejected before writes',
    () async {
      final services = await _initialize();
      services.progress.saveReaderPosition('bahubali', 3);
      final baseline =
          jsonDecode(jsonEncode(BackupService().createBackup()))
              as Map<String, dynamic>;
      expect(
        () => BackupService.decodeAndValidate('{bad json'),
        throwsFormatException,
      );

      final wrongApp = jsonDecode(jsonEncode(baseline)) as Map<String, dynamic>;
      wrongApp['app'] = 'Other';
      expect(
        () => BackupService.decodeAndValidate(jsonEncode(wrongApp)),
        throwsFormatException,
      );
      final unsupported =
          jsonDecode(jsonEncode(baseline)) as Map<String, dynamic>;
      unsupported['backupVersion'] = 2;
      expect(
        () => BackupService.decodeAndValidate(jsonEncode(unsupported)),
        throwsFormatException,
      );
      final oldAppVersion =
          jsonDecode(jsonEncode(baseline)) as Map<String, dynamic>;
      oldAppVersion['appVersion'] = '0.5.0';
      expect(
        BackupService.decodeAndValidate(jsonEncode(oldAppVersion)).appVersion,
        '0.5.0',
      );
      final corrupt = jsonDecode(jsonEncode(baseline)) as Map<String, dynamic>;
      corrupt['data']['progress']['readerPositions'] = {'bahubali': 9999};
      expect(
        () => BackupService.decodeAndValidate(jsonEncode(corrupt)),
        throwsFormatException,
      );
      expect(services.progress.readerPosition('bahubali'), 3);
    },
  );

  test(
    'backup file uses a friendly JSON name and replaces stale temp copies',
    () async {
      await _initialize();
      final directory = await Directory.systemTemp.createTemp(
        'balnadu-backup-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final stale = File('${directory.path}/Balnadu_Backup_old.json');
      final legacy = File('${directory.path}/balnadu_export_old.json');
      final unrelated = File('${directory.path}/keep.apk');
      await stale.writeAsString('old');
      await legacy.writeAsString('old');
      await unrelated.writeAsString('keep');

      final file = await BackupService().writeTemporaryBackup(
        directory,
        timestamp: DateTime(2026, 9, 25),
      );
      expect(file.uri.pathSegments.last, 'Balnadu_Backup_2026-09-25.json');
      expect(
        BackupService.decodeAndValidate(await file.readAsString()).appVersion,
        '1.0.0',
      );
      expect(await stale.exists(), isFalse);
      expect(await legacy.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
      expect(
        directory.listSync().whereType<File>().where(
          (item) => item.uri.pathSegments.last.startsWith('Balnadu_Backup_'),
        ),
        hasLength(1),
      );
    },
  );

  test(
    'share image clearing leaves backups, APKs and unrelated files intact',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'balnadu-share-cache-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final generated = File('${directory.path}/thirtu_achievement_1.png');
      final backup = File('${directory.path}/Balnadu_Backup_2026-09-25.json');
      final apk = File('${directory.path}/Balnadu.apk');
      final art = File('${directory.path}/story.jpg');
      for (final file in [generated, backup, apk, art]) {
        await file.writeAsBytes([1, 2, 3]);
      }

      expect(await ShareImageCacheService.clearGeneratedImages(directory), 1);
      expect(await generated.exists(), isFalse);
      expect(await backup.exists(), isTrue);
      expect(await apk.exists(), isTrue);
      expect(await art.exists(), isTrue);
      expect(await ShareImageCacheService.clearGeneratedImages(directory), 0);
    },
  );
}
