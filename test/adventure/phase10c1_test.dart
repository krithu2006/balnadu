import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/access.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/access.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/catalog.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/progress.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/screen.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/session.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../tool/comic_floating_review_test.dart' show loadFonts;
import '../../tool/phase_09c_quiz_review_test.dart' show mount, snap;
import '../color_theme_test.dart' show initialize;
import 'phase10b_pilot_test.dart' show waitImages;

const capture = bool.fromEnvironment('FOREST_CAPTURE');
Finder k(String key) => find.byKey(ValueKey(key));

Future<void> tap(WidgetTester tester, String id) async {
  final finder = k(id);
  await Scrollable.ensureVisible(tester.element(finder), alignment: .45);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> photo(WidgetTester tester, GlobalKey key, String name) async {
  if (!capture) return;
  await waitImages(tester);
  await snap(tester, key, name);
}

Future<ForestProgress> checkpoint() async {
  final prefs = await SharedPreferences.getInstance();
  return ForestProgress(
    prefs,
    Get.find<ProfileService>().activeProfileId.value,
    () => true,
  )..load();
}

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });

  test(
    '24 unique sourced records, fixed Digambara associations and separated assets',
    () {
      const ids =
          'adinatha ajitanatha sambhavanatha abhinandana sumatinatha padmaprabha suparshvanatha chandraprabha pushpadanta shitalanatha shreyansanatha vasupujya vimalanatha anantanatha dharmanatha shantinatha kunthunatha aranatha mallinatha munisuvrata naminatha neminatha parshvanatha mahavira';
      expect(forestCatalog.map((item) => item.id), ids.split(' '));
      expect(forestCatalog.map((item) => item.emblem.$1), [
        'Bull',
        'Elephant',
        'Horse',
        'Monkey',
        'Chakva (ruddy shelduck)',
        'Red lotus',
        'Jain swastika',
        'Crescent moon',
        'Crocodile',
        'Kalpavriksha (wish-bearing tree)',
        'Rhinoceros',
        'Water buffalo',
        'Wild boar',
        'Porcupine',
        'Vajra staff',
        'Deer',
        'Goat',
        'Fish',
        'Water pot (kalasha)',
        'Tortoise',
        'Blue lotus',
        'Conch shell',
        'Snake',
        'Lion',
      ]);
      for (final (i, item) in forestCatalog.indexed) {
        expect(item.order, i + 1);
        expect(item.approval, ForestApproval.ownerReviewPending);
        expect(item.source, startsWith('https://'));
        expect(item.illustration, startsWith('assets/adventure/lanchhana/'));
        expect(File(item.illustration).lengthSync(), greaterThan(400));
        for (final text in [item.name, item.emblem, item.observation]) {
          expect({text.$1, text.$2, text.$3}, hasLength(3));
          expect(text.$2, matches(RegExp(r'[\u0c80-\u0cff]')));
          expect(text.$3, matches(RegExp(r'[\u0900-\u097f]')));
        }
      }
      final forbidden = RegExp(
        r'assets/stories/|sample_stories|learning_games|sample_quiz|classic_review|interactive_quiz|ProgressService|readerPosition|comicPosition',
      );
      for (final file in Directory(
        'lib/features/adventure/lanchhana',
      ).listSync().whereType<File>()) {
        expect(
          file.readAsStringSync(),
          isNot(matches(forbidden)),
          reason: file.path,
        );
      }
    },
  );

  test('varied rounds cover all entries and serialize board and sequence', () {
    final covered = <String>{};
    final starts = <int>{};
    for (var seed = 0; seed < 240; seed++) {
      final hunt = ForestRound.start(
        ForestActivity.hunt,
        ForestDifficulty.advanced,
        seed,
      );
      expect(hunt.choices.toSet(), hasLength(6));
      expect(hunt.choices, contains(hunt.target));
      covered.addAll(hunt.records.map((item) => item.id));
      hunt.reveal(hunt.choices.first.id);
      final restored = ForestRound.restore(hunt.toJson())!;
      expect(restored.choices, hunt.choices);
      expect(restored.answer, hunt.answer);
      restored.nextDiscovery();
      expect(restored.cursor, 1);
      final trail = ForestRound.start(
        ForestActivity.trail,
        ForestDifficulty.advanced,
        seed,
      );
      expect(trail.correctOrder, isFalse);
      starts.add(trail.records.first.order);
      for (final (index, item) in trail.records.indexed) {
        trail.move(trail.order.indexOf(item), index);
      }
      trail.checked = true;
      expect(ForestRound.restore(trail.toJson())!.complete, isTrue);
    }
    expect(covered, hasLength(24));
    expect(starts, hasLength(19));
    expect(ForestRound.restore({'activity': 'alien'}), isNull);
  });

  test(
    'offline checkpoint belongs to one profile and a stale owner cannot save',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      var active = 'a';
      final a = ForestProgress(prefs, 'a', () => active == 'a');
      a.round = ForestRound.start(
        ForestActivity.pairs,
        ForestDifficulty.beginner,
        42,
      );
      final record = a.round!.records.first;
      a.round!.selectName(record.id);
      expect(a.round!.match(a.round!.records.last.id), isFalse);
      expect(a.round!.match(record.id), isTrue);
      a.explored.add(record.id);
      expect(await a.save(), isTrue);
      active = 'b';
      final b = ForestProgress(prefs, 'b', () => active == 'b')..load();
      expect(b.explored, isEmpty);
      expect(b.round, isNull);
      a.explored.clear();
      expect(await a.save(), isFalse);
      active = 'a';
      final restored = ForestProgress(prefs, 'a', () => active == 'a')..load();
      expect(restored.round!.matched, {record.id});
      expect(restored.explored, {record.id});
      restored.round = ForestRound.start(
        ForestActivity.trail,
        ForestDifficulty.explorer,
        7,
      );
      await restored.save();
      final later = ForestProgress(prefs, 'a', () => active == 'a');
      await later.loadLatest();
      expect(
        later
            .roundFor(ForestActivity.pairs, ForestDifficulty.beginner)
            ?.matched,
        {record.id},
      );
    },
  );

  testWidgets(
    'banyan is a preview without the Forest flag and routes with both flags',
    (t) async {
      await initialize();
      final frame = GlobalKey();
      await mount(t, frame, HomeScreen(), width: 390, reduced: true);
      await tap(t, 'mode_play');
      await waitImages(t);
      await tap(t, 'landmark_symbols');
      expect(
        find.byType(LanchhanaForestScreen),
        lanchhanaReview ? findsOneWidget : findsNothing,
      );
      if (!lanchhanaReview) {
        expect(k('destination_preview_dialog'), findsOneWidget);
        await photo(t, frame, 'before/forest-preview');
      } else {
        await tap(t, 'forest_back');
        await tap(t, 'label_symbols');
        expect(find.byType(LanchhanaForestScreen), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    },
    skip: !adventureReview,
  );

  testWidgets(
    'all activities work offline without reading and save a resumable round',
    (t) async {
      await initialize();
      final frame = GlobalKey();
      await mount(
        t,
        frame,
        const LanchhanaForestScreen(),
        width: 390,
        reduced: true,
      );
      await t.pumpAndSettle();
      await photo(t, frame, 'after/entrance');
      await photo(t, frame, 'after/difficulty');
      await tap(t, 'forest_open_hunt');
      await photo(t, frame, 'after/hunt');
      await photo(t, frame, 'frames/hunt/00');
      await tap(t, 'forest_hint');
      await photo(t, frame, 'after/hint');
      await photo(t, frame, 'frames/hunt/01');
      var round = (await checkpoint()).round!;
      await tap(
        t,
        'forest_hunt_${round.choices.firstWhere((item) => item != round.target).id}',
      );
      await photo(t, frame, 'after/feedback');
      await photo(t, frame, 'frames/hunt/02');
      await tap(t, 'forest_next');
      await tap(t, 'forest_hunt_view');
      await photo(t, frame, 'after/accessible-hunt');
      await tap(t, 'forest_back');
      await tap(t, 'forest_resume');
      expect((await checkpoint()).round!.cursor, 1);
      await photo(t, frame, 'frames/hunt/03');
      await tap(t, 'forest_back');
      await tap(t, 'forest_open_pairs');
      round = (await checkpoint()).round!;
      await photo(t, frame, 'after/pairs');
      await photo(t, frame, 'frames/pairs/00');
      for (final (i, record) in round.records.indexed) {
        await tap(t, 'forest_pair_name_${record.id}');
        await photo(t, frame, 'frames/pairs/0${i * 2 + 1}');
        await tap(t, 'forest_pair_emblem_${record.id}');
        await photo(t, frame, 'frames/pairs/0${i * 2 + 2}');
      }
      expect((await checkpoint()).round!.complete, isTrue);
      await photo(t, frame, 'after/completion');
      await tap(t, 'forest_back');
      await tap(t, 'forest_open_trail');
      round = (await checkpoint()).round!;
      await photo(t, frame, 'after/trail');
      await photo(t, frame, 'frames/trail/00');
      await tap(t, 'forest_check');
      await photo(t, frame, 'frames/trail/01');
      var frameNo = 2;
      for (final (correct, item) in round.records.indexed) {
        while (round.order.indexOf(item) > correct) {
          await tap(t, 'forest_up_${item.id}');
          final index = round.order.indexOf(item);
          round.move(index, index - 1);
          await photo(
            t,
            frame,
            'frames/trail/${(frameNo++).toString().padLeft(2, '0')}',
          );
        }
      }
      await tap(t, 'forest_check');
      expect((await checkpoint()).round!.complete, isTrue);
      await photo(
        t,
        frame,
        'frames/trail/${frameNo.toString().padLeft(2, '0')}',
      );
      await tap(t, 'forest_back');
      await tap(t, 'forest_open_album');
      await photo(t, frame, 'after/album');
      await tap(t, 'forest_album_mahavira');
      expect(find.text('24 / 24'), findsOneWidget);
      await photo(t, frame, 'after/album-entry');
      expect(t.takeException(), isNull);
    },
    skip: !lanchhanaReview,
  );

  for (final (lang, size) in [
    ('kn', const Size(320, 640)),
    ('hi', const Size(1100, 800)),
  ]) {
    testWidgets('large-text localized Forest $lang $size', (t) async {
      await initialize();
      final frame = GlobalKey();
      await mount(
        t,
        frame,
        const LanchhanaForestScreen(),
        language: lang,
        width: size.width.toInt(),
        scale: 1.75,
        accessibleNavigation: true,
        reduced: true,
      );
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      await photo(t, frame, 'after/$lang-entrance');
      await tap(t, 'forest_open_hunt');
      expect(k('forest_hunt_view'), findsNothing);
      await photo(t, frame, 'after/$lang-large-text');
      await tap(t, 'forest_back');
      await tap(t, 'forest_open_trail');
      await photo(t, frame, 'after/$lang-trail');
      expect(t.takeException(), isNull);
    }, skip: !lanchhanaReview);
  }

  testWidgets('quiet hours remove activity actions and suspend access', (
    t,
  ) async {
    await initialize();
    final parent = Get.find<ParentService>();
    await mount(
      t,
      GlobalKey(),
      const LanchhanaForestScreen(),
      width: 390,
      reduced: true,
    );
    await t.pumpAndSettle();
    expect(k('forest_open_hunt'), findsOneWidget);
    parent.quietHoursEnabled.value = true;
    parent.quietHoursStart.value = 0;
    parent.quietHoursEnd.value = 23 * 60 + 59;
    await t.pumpAndSettle();
    expect(k('forest_open_hunt'), findsNothing);
  }, skip: !lanchhanaReview);
}
