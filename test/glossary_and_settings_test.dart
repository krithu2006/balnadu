import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/models/story_page.dart';
import 'package:jain_stories_app/models/story_progress.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  group('GlossaryService matching', () {
    late GlossaryService glossary;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      // LanguageService scopes its stored locale per child profile.
      await Get.putAsync(() => ProfileService().init());
      await Get.putAsync(() => LanguageService().init());
      // GetMaterialApp normally installs these; without a widget tree, `.tr`
      // would otherwise hand back the raw key and every content check would
      // pass against nothing.
      Get.addTranslations(AppTranslations().keys);
      glossary = Get.put(GlossaryService());
    });

    test('matches a known term case-insensitively', () {
      final matches = glossary.findMatches('He practised ahimsa every day.');
      expect(matches, hasLength(1));
      expect(matches.single.termId, 'Ahimsa');
      expect(matches.single.matchedText, 'ahimsa');
    });

    test('does not match inside a longer word', () {
      // The whole point of the word-boundary guard: "Ahimsawala" contains
      // "Ahimsa" but is not the term.
      expect(glossary.findMatches('Ahimsawala walked by.'), isEmpty);
      expect(glossary.findMatches('superMoksha'), isEmpty);
    });

    test('matches terms adjacent to punctuation', () {
      final matches = glossary.findMatches('What is Moksha, really?');
      expect(matches.map((m) => m.termId), ['Moksha']);
    });

    test('prefers the longest term when one contains another', () {
      final matches = glossary.findMatches('He attained Kevala Jnana today.');
      expect(matches.map((m) => m.termId), ['Kevala Jnana']);
    });

    test('finds multiple distinct terms in reading order', () {
      final matches = glossary.findMatches(
        'Ahimsa and Aparigraha guide a Digambara monk.',
      );
      expect(
        matches.map((m) => m.termId),
        ['Ahimsa', 'Aparigraha', 'Digambara'],
      );
    });

    test('returns nothing for text with no known terms', () {
      expect(glossary.findMatches('The king had two sons.'), isEmpty);
    });

    test('every term has a definition and pronunciation in all 3 languages',
        () {
      for (final locale in LanguageService.supported) {
        Get.find<LanguageService>().setLanguage(locale);
        for (final term in glossary.allTerms) {
          expect(term.term.trim(), isNotEmpty,
              reason: '${term.id} term in ${locale.languageCode}');
          expect(term.pronunciation.trim(), isNotEmpty,
              reason: '${term.id} pronunciation in ${locale.languageCode}');
          expect(term.definition.trim(), isNotEmpty,
              reason: '${term.id} definition in ${locale.languageCode}');
        }
      }
    });

    test('matches the localised spelling too', () {
      Get.find<LanguageService>().setLanguage(LanguageService.kannada);
      final matches = glossary.findMatches('ಅವನು ಅಹಿಂಸೆ ಪಾಲಿಸಿದನು.');
      expect(matches.map((m) => m.termId), ['Ahimsa']);
    });

    // The glossary is independent of the stories, so these pin down that the
    // terms it knows actually fire against the shipped prose — in every
    // language, including the ones where the term is spelled in its own
    // script.
    //
    // These deliberately search the whole story rather than pinning a scene
    // index. The prose has been re-authored more than once (Bahubali grew
    // from 17 scenes to 24, and Mahamastakabhisheka now belongs to the
    // Shravanabelagola story), and an index frozen into the test only ever
    // reports that the content moved — never that the glossary broke, which
    // is what this is here to catch.
    group('finds terms in the real story text', () {
      Iterable<String> termsIn(List<StoryPage> pages) =>
          pages.expand((page) => glossary.findMatches(page.text)).map(
                (m) => m.termId,
              );

      for (final locale in LanguageService.supported) {
        final code = locale.languageCode;

        test('Tirthankara is underlined somewhere in Bahubali ($code)', () {
          Get.find<LanguageService>().setLanguage(locale);
          expect(termsIn(bahubaliStory().pages), contains('Tirthankara'));
        });

        test(
          'Mahamastakabhisheka is underlined in Shravanabelagola ($code)',
          () {
            Get.find<LanguageService>().setLanguage(locale);
            expect(
              termsIn(shravanabelagolaStory().pages),
              contains('Mahamastakabhisheka'),
            );
          },
        );
      }

      test('every match resolves to a term with a definition', () {
        for (final locale in LanguageService.supported) {
          Get.find<LanguageService>().setLanguage(locale);
          for (final page in bahubaliStory().pages) {
            for (final match in glossary.findMatches(page.text)) {
              final term = glossary.byId(match.termId);
              expect(term, isNotNull,
                  reason: '${match.termId} matched but has no entry');
              expect(term!.definition.trim(), isNotEmpty);
            }
          }
        }
      });
    });
  });

  group('Bahubali story content', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      // LanguageService scopes its stored locale per child profile.
      await Get.putAsync(() => ProfileService().init());
      await Get.putAsync(() => LanguageService().init());
      // GetMaterialApp normally installs these; without a widget tree, `.tr`
      // would otherwise hand back the raw key and every content check would
      // pass against nothing.
      Get.addTranslations(AppTranslations().keys);
    });

    test('runs as 24 chapterless scenes', () {
      final story = bahubaliStory();
      expect(story.pages, hasLength(24));
      // The rewritten prose is deliberately one continuous read rather than
      // the retired 6-chapter cut, so nothing should announce a chapter
      // boundary part-way through it.
      expect(story.chapters, isEmpty);
      expect(story.pages.map((p) => p.chapter).toSet(), {1});
      expect(
        [for (var i = 0; i < story.pages.length; i++) i]
            .where(story.isChapterEnd),
        isEmpty,
      );
    });

    test('every scene carries an authored mood', () {
      // Mood drives the reader's per-page wash and motif. A page left on the
      // default would quietly render as generic gold, so assert the set is
      // actually varied rather than that each value is non-null.
      final moods = bahubaliStory().pages.map((p) => p.mood).toSet();
      expect(moods.length, greaterThan(3));
    });

    test('every scene has a title and body in all 3 languages', () {
      for (final locale in LanguageService.supported) {
        Get.find<LanguageService>().setLanguage(locale);
        final story = bahubaliStory();
        for (var i = 0; i < story.pages.length; i++) {
          final page = story.pages[i];
          final where = 'scene ${i + 1} in ${locale.languageCode}';
          // An untranslated key falls through as the key itself.
          expect(page.title, isNot(startsWith('scene')), reason: where);
          expect(page.text, isNot(startsWith('bahubali_scene')),
              reason: where);
          expect(page.text.trim().length, greaterThan(80), reason: where);
        }
        for (final chapter in story.chapters) {
          expect(chapter.title, isNot(startsWith('chapter')),
              reason: 'chapter ${chapter.number} in ${locale.languageCode}');
        }
      }
    });

    test('illustrated scenes point at their own art, text scenes at none', () {
      // Only some scenes are illustrated now — the rest are text-only and
      // must carry no image path at all, or the reader would reserve an art
      // column for a picture that does not exist.
      final story = bahubaliStory();
      var illustrated = 0;
      for (var i = 0; i < story.pages.length; i++) {
        final page = story.pages[i];
        final number = (i + 1).toString().padLeft(2, '0');
        if (page.layoutType == StoryPageLayout.textOnly) {
          expect(page.imagePath, isEmpty, reason: 'scene ${i + 1}');
        } else {
          illustrated++;
          expect(
            page.imagePath,
            'assets/images/stories/bahubali/page_$number.png',
          );
        }
      }
      expect(illustrated, greaterThan(0));
    });
  });

  group('Bahubali quiz', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      // LanguageService scopes its stored locale per child profile.
      await Get.putAsync(() => ProfileService().init());
      await Get.putAsync(() => LanguageService().init());
      // GetMaterialApp normally installs these; without a widget tree, `.tr`
      // would otherwise hand back the raw key and every content check would
      // pass against nothing.
      Get.addTranslations(AppTranslations().keys);
    });

    test('has 10 four-option questions, translated, worth 100 points', () {
      for (final locale in LanguageService.supported) {
        Get.find<LanguageService>().setLanguage(locale);
        final quiz = bahubaliQuiz();
        expect(quiz, hasLength(10));
        expect(quiz.length * pointsPerQuestion, 100);
        for (final q in quiz) {
          expect(q.options, hasLength(4));
          expect(q.correctOptionIndex, inInclusiveRange(0, 3));
          expect(q.question, isNot(startsWith('quiz_q')),
              reason: '${q.id} in ${locale.languageCode}');
          for (final option in q.options) {
            expect(option, isNot(startsWith('quiz_q')),
                reason: '${q.id} option in ${locale.languageCode}');
          }
        }
      }
    });

    test('star thresholds scale with the total', () {
      // 3 stars from 80%, 2 from 50% — the same ratios the old 50-point
      // quiz used, so a child's rating doesn't change meaning.
      expect(starsForScore(100, 100), 3);
      expect(starsForScore(80, 100), 3);
      expect(starsForScore(70, 100), 2);
      expect(starsForScore(50, 100), 2);
      expect(starsForScore(40, 100), 1);
      expect(starsForScore(0, 100), 1);
      // Still correct if a future story ships a different question count.
      expect(starsForScore(40, 50), 3);
      expect(starsForScore(25, 50), 2);
    });
  });

  group('Reader position', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      // ProgressService reads through the active profile's scoped keys.
      await Get.putAsync(() => ProfileService().init());
    });

    test('only moves forward, and survives a service restart', () async {
      const id = 'bahubali_shravanabelagola';
      final progress = await ProgressService().init();
      expect(progress.hasResumePoint(id), isFalse);

      progress.saveReaderPosition(id, 6);
      expect(progress.readerPosition(id), 6);

      // Flipping back to re-read scene 3 must not lose the child's place.
      progress.saveReaderPosition(id, 2);
      expect(progress.readerPosition(id), 6);

      final reloaded = await ProgressService().init();
      expect(reloaded.readerPosition(id), 6);

      // Finishing the story drops the resume point.
      reloaded.clearReaderPosition(id);
      expect((await ProgressService().init()).hasResumePoint(id), isFalse);
    });
  });

  group('Reader text size', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      // SettingsService stores its preferences per child profile.
      await Get.putAsync(() => ProfileService().init());
    });

    test('sizes are meaningfully different between steps', () {
      const small = ReaderTextSize.small;
      const medium = ReaderTextSize.medium;
      const large = ReaderTextSize.large;

      expect(small.bodySize, 14);
      expect(medium.bodySize, 18);
      expect(large.bodySize, 24);
      // Large should be a clear jump, not a nudge.
      expect(large.bodySize - small.bodySize, greaterThanOrEqualTo(8));
      expect(small.titleSize, lessThan(large.titleSize));
    });

    test('selected size persists across a service restart', () async {
      final settings = await SettingsService().init();
      settings.setTextSize(ReaderTextSize.large);

      // A fresh instance reads the same SharedPreferences store.
      final reloaded = await SettingsService().init();
      expect(reloaded.textSize.value, ReaderTextSize.large);
    });

    test('turning narration off also turns autoplay off', () async {
      final settings = await SettingsService().init();
      settings.setAudioNarrationEnabled(true);
      settings.setAutoplayNarration(true);

      settings.setAudioNarrationEnabled(false);
      expect(settings.autoplayNarration.value, isFalse);
    });
  });
}
