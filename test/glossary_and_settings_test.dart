import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  group('GlossaryService matching', () {
    late GlossaryService glossary;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
      await Get.putAsync(() => LanguageService().init());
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
  });

  group('Reader text size', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Get.reset();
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
