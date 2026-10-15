import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/data/chanakya_sequence.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);

  test('legacy event positions align, and out-of-range values are bounded', () {
    expect(chanakyaResumeIndex(1, comic: false), 15);
    expect(chanakyaResumeIndex(7, comic: false), 35);
    expect(chanakyaResumeIndex(13, comic: false), 40);
    expect(chanakyaResumeIndex(14, comic: false), 41);
    expect(chanakyaResumeIndex(10, comic: true), 40);
    expect(chanakyaResumeIndex(-4, comic: true), 0);
    expect(chanakyaResumeIndex(999, comic: false), 41);
    expect(chanakyaResumeIndex(999, comic: true), 40);
  });

  test(
    'migration is scoped, idempotent, and preserves unrelated progress',
    () async {
      await initialize({
        'progress_reader_positions': jsonEncode({
          'chanakya_muni': 7,
          'bahubali': 4,
        }),
        'progress_comic_positions': jsonEncode({
          'chanakya_muni': 10,
          'bahubali': 3,
        }),
        'progress_comics_completed': 9,
        'progress_total_reading_seconds': 300,
      });
      final progress = Get.find<ProgressService>();
      expect(progress.readerPosition('chanakya_muni'), 35);
      expect(progress.comicPosition('chanakya_muni'), 40);
      expect(progress.readerPosition('bahubali'), 4);
      expect(progress.comicPosition('bahubali'), 3);
      expect(progress.comicsCompleted.value, 9);
      expect(progress.totalReadingSeconds.value, 300);
      await progress.reloadFromStorage();
      await progress.reloadFromStorage();
      expect(progress.readerPosition('chanakya_muni'), 35);
      expect(progress.comicPosition('chanakya_muni'), 40);
      final profiles = Get.find<ProfileService>();
      final prefs = await SharedPreferences.getInstance();
      final other = ProfileService.scopedKeyFor(
        'profile_other',
        'progress_reader_positions',
      );
      await prefs.setString(other, jsonEncode({'chanakya_muni': 7}));
      await progress.reloadFromStorage();
      expect(jsonDecode(prefs.getString(other)!)['chanakya_muni'], 7);
      expect(
        prefs.getInt(profiles.scopedKey('progress_chanakya_content_version')),
        2,
      );
    },
  );

  test(
    'an interrupted migration replays the journal without remapping',
    () async {
      await initialize();
      final profiles = Get.find<ProfileService>();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        profiles.scopedKey('progress_chanakya_content_version'),
        1,
      );
      await prefs.setString(
        profiles.scopedKey('progress_reader_positions'),
        jsonEncode({'chanakya_muni': 15}),
      );
      await prefs.setString(
        profiles.scopedKey('progress_comic_positions'),
        jsonEncode({'chanakya_muni': 1}),
      );
      await prefs.setString(
        profiles.scopedKey('progress_chanakya_migration_v2'),
        jsonEncode({
          'reader': {'chanakya_muni': 15},
          'comic': {'chanakya_muni': 15},
        }),
      );
      final progress = Get.find<ProgressService>();
      await progress.reloadFromStorage();
      expect(progress.readerPosition('chanakya_muni'), 15);
      expect(progress.comicPosition('chanakya_muni'), 15);
      expect(
        prefs.containsKey(profiles.scopedKey('progress_chanakya_migration_v2')),
        isFalse,
      );
    },
  );

  test(
    'old backups migrate; new backups retain their exact positions',
    () async {
      await initialize();
      await Get.find<LanguageService>().init();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('chanakya_muni', 7);
      progress.saveComicPosition('chanakya_muni', 5);
      final current = BackupService().createBackup();
      await BackupService().restore(
        BackupService.decodeAndValidate(jsonEncode(current)),
      );
      expect(progress.readerPosition('chanakya_muni'), 7);
      expect(progress.comicPosition('chanakya_muni'), 5);
      final old = jsonDecode(jsonEncode(current)) as Map<String, dynamic>;
      (old['data']['progress'] as Map).remove('chanakyaContentVersion');
      await BackupService().restore(
        BackupService.decodeAndValidate(jsonEncode(old)),
      );
      expect(progress.readerPosition('chanakya_muni'), 35);
      expect(progress.comicPosition('chanakya_muni'), 35);
      await progress.reloadFromStorage();
      expect(progress.readerPosition('chanakya_muni'), 35);
    },
  );
}
