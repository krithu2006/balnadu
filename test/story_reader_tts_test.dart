import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  test(
    'Story Reader maps every supported language to its device TTS locale',
    () {
      expect(ReaderController.ttsLocaleFor(const Locale('en', 'US')), 'en-US');
      expect(ReaderController.ttsLocaleFor(const Locale('hi', 'IN')), 'hi-IN');
      expect(ReaderController.ttsLocaleFor(const Locale('kn', 'IN')), 'kn-IN');
    },
  );

  test('all three prose stories expose readable page text to TTS', () {
    for (final id in const ['bahubali', 'shravanabelagola', 'parshvanath']) {
      final story = storyForId(id);
      expect(story.pages, isNotEmpty, reason: '$id must contain prose pages');
      expect(
        story.pages.every((page) => page.text.trim().isNotEmpty),
        isTrue,
        reason: '$id must not expose an empty page to narration',
      );
    }
  });

  test(
    'speak-time text stays synchronized for all 3 languages x 3 stories',
    () {
      Get.addTranslations(AppTranslations().keys);
      const storyIds = ['bahubali', 'shravanabelagola', 'parshvanath'];
      for (final locale in LanguageService.supported) {
        Get.updateLocale(locale);
        for (final storyId in storyIds) {
          final source = ReaderController.localizedNarrationTextFor(storyId, 0);
          final sanitized = ReaderController.sanitizeNarrationText(source);
          expect(source, storyForId(storyId).pages.first.text);
          expect(sanitized, isNotEmpty);
          switch (locale.languageCode) {
            case 'hi':
              expect(source, matches(RegExp(r'[\u0900-\u097F]')));
            case 'kn':
              expect(source, matches(RegExp(r'[\u0C80-\u0CFF]')));
            default:
              expect(source, matches(RegExp('[A-Za-z]')));
          }
        }
      }
      Get.updateLocale(LanguageService.english);
    },
  );

  test('voice ranking prefers a reliable local voice over a network voice', () {
    final selected = ReaderController.preferredVoiceFor(const [
      {
        'name': 'en-us-basic-local',
        'locale': 'en-US',
        'quality': 'normal',
        'network_required': '0',
      },
      {
        'name': 'en-us-neural-network',
        'locale': 'en-US',
        'quality': 'very high',
        'network_required': '1',
      },
      {
        'name': 'hi-in-neural-network',
        'locale': 'hi-IN',
        'quality': 'very high',
        'network_required': '1',
      },
    ], 'en-US');

    expect(selected, {'name': 'en-us-basic-local', 'locale': 'en-US'});
  });

  test('network voice remains usable when it is the only locale match', () {
    final selected = ReaderController.preferredVoiceFor(const [
      {
        'name': 'kn-in-neural-network',
        'locale': 'kn-IN',
        'quality': 'very high',
        'network_required': '1',
      },
      {
        'name': 'en-us-local',
        'locale': 'en-US',
        'quality': 'normal',
        'network_required': '0',
      },
    ], 'kn-IN');

    expect(selected, {'name': 'kn-in-neural-network', 'locale': 'kn-IN'});
  });

  test('web rate maps the saved normal value to Web Speech normal speed', () {
    expect(ReaderController.speechRateForPlatform(.50, isWeb: true), 1.0);
    expect(ReaderController.speechRateForPlatform(.50, isWeb: false), .50);
    expect(ReaderController.speechRateForPlatform(.35, isWeb: true), .70);
    expect(ReaderController.speechRateForPlatform(.70, isWeb: true), 1.40);
  });

  test('voice ranking accepts underscore locale variants', () {
    final selected = ReaderController.preferredVoiceFor(const [
      {'name': 'kannada-enhanced', 'locale': 'kn_IN', 'quality': 'high'},
    ], 'kn-IN');

    expect(selected?['name'], 'kannada-enhanced');
  });

  test('voice ranking honors gender metadata when the platform exposes it', () {
    const voices = [
      {
        'name': 'story-male',
        'locale': 'en-US',
        'quality': 'high',
        'gender': 'male',
      },
      {
        'name': 'story-female',
        'locale': 'en-US',
        'quality': 'high',
        'gender': 'female',
      },
    ];

    expect(
      ReaderController.preferredVoiceFor(
        voices,
        'en-US',
        genderPreference: NarrationVoiceGender.male,
      )?['name'],
      'story-male',
    );
    expect(
      ReaderController.preferredVoiceFor(
        voices,
        'en-US',
        genderPreference: NarrationVoiceGender.female,
      )?['name'],
      'story-female',
    );
  });

  test(
    'female selection uses a voice-name hint when gender metadata is absent',
    () {
      final selection = ReaderController.voiceSelectionFor(
        const [
          {'name': 'en-US-Samantha', 'locale': 'en-US', 'quality': 'normal'},
          {'name': 'en-US-George', 'locale': 'en-US', 'quality': 'high'},
        ],
        'en-US',
        genderPreference: NarrationVoiceGender.female,
      );

      expect(selection?.voice['name'], 'en-US-Samantha');
      expect(selection?.matchesGenderPreference, isTrue);
    },
  );

  test('female selection reports when a platform exposes no female hint', () {
    final selection = ReaderController.voiceSelectionFor(
      const [
        {'name': 'en-US-engine-one', 'locale': 'en-US', 'quality': 'high'},
      ],
      'en-US',
      genderPreference: NarrationVoiceGender.female,
    );

    expect(selection?.voice['name'], 'en-US-engine-one');
    expect(selection?.matchesGenderPreference, isFalse);
  });

  test('web null speak result means queued successfully, not unavailable', () {
    expect(ReaderController.speakResultWasAccepted(null, isWeb: true), isTrue);
    expect(ReaderController.speakResultWasAccepted(1, isWeb: true), isTrue);
    expect(ReaderController.speakResultWasAccepted(0, isWeb: true), isFalse);
  });

  test('native platforms still require the documented success result', () {
    expect(ReaderController.speakResultWasAccepted(1, isWeb: false), isTrue);
    expect(
      ReaderController.speakResultWasAccepted(null, isWeb: false),
      isFalse,
    );
    expect(ReaderController.speakResultWasAccepted(0, isWeb: false), isFalse);
  });

  test('narration removes dialogue quotes without changing punctuation', () {
    const source =
        'Parshvanath hurried toward Kamatha and gently stopped him. “Please do not cut that log,” he said. “There are two living snakes inside it.”';

    expect(
      ReaderController.sanitizeNarrationText(source),
      'Parshvanath hurried toward Kamatha and gently stopped him. Please do not cut that log, he said. There are two living snakes inside it.',
    );
  });

  test('narration collapses redundant punctuation and keeps apostrophes', () {
    const source =
        "Parshvanath’s request was clear... Kamatha's anger grew!! Was it wise??";

    expect(
      ReaderController.sanitizeNarrationText(source),
      "Parshvanath’s request was clear. Kamatha's anger grew! Was it wise?",
    );
  });

  test('the same quote cleanup handles Hindi and Kannada text', () {
    expect(
      ReaderController.sanitizeNarrationText('उसने कहा, “शांत रहो...”'),
      'उसने कहा, शांत रहो.',
    );
    expect(
      ReaderController.sanitizeNarrationText('ಅವರು ಹೇಳಿದರು, “ಶಾಂತವಾಗಿರಿ...”'),
      'ಅವರು ಹೇಳಿದರು, ಶಾಂತವಾಗಿರಿ.',
    );
  });

  test('English karaoke keeps using native UTF-16 word offsets', () {
    const text = 'Kind words bring peace.';
    final start = text.indexOf('bring');
    final range = ReaderController.displayedWordRangeForProgress(
      displayed: text,
      spoken: text,
      start: start,
      end: start + 'bring'.length,
      word: 'bring',
    );

    expect(range, (start, start + 'bring'.length));
  });

  test(
    'Hindi karaoke maps grapheme offsets and excludes danda punctuation',
    () {
      const displayed = 'उसने कहा, “शांत रहो।”';
      final spoken = ReaderController.sanitizeNarrationText(displayed);
      const target = 'शांत';
      final targetStart = spoken.indexOf(target);
      final graphemeStart = spoken.substring(0, targetStart).characters.length;
      final graphemeEnd = spoken
          .substring(0, targetStart + target.length)
          .characters
          .length;
      final range = ReaderController.displayedWordRangeForProgress(
        displayed: displayed,
        spoken: spoken,
        start: graphemeStart,
        end: graphemeEnd,
        word: target,
      );

      final displayStart = displayed.indexOf(target);
      expect(range, (displayStart, displayStart + target.length));
    },
  );

  test('Kannada karaoke maps grapheme offsets with combining characters', () {
    const displayed = 'ಅವರು ಹೇಳಿದರು, “ಶಾಂತವಾಗಿರಿ.”';
    final spoken = ReaderController.sanitizeNarrationText(displayed);
    const target = 'ಶಾಂತವಾಗಿರಿ';
    final targetStart = spoken.indexOf(target);
    final graphemeStart = spoken.substring(0, targetStart).characters.length;
    final graphemeEnd = spoken
        .substring(0, targetStart + target.length)
        .characters
        .length;
    final range = ReaderController.displayedWordRangeForProgress(
      displayed: displayed,
      spoken: spoken,
      start: graphemeStart,
      end: graphemeEnd,
      word: target,
    );

    final displayStart = displayed.indexOf(target);
    expect(range, (displayStart, displayStart + target.length));
  });

  test('real Parshvanath Hindi prose keeps every Devanagari word', () {
    const source =
        'पार्श्वनाथ शीघ्रता से कमठ के पास पहुँचे और विनम्रता से उसे रोका। उन्होंने कहा, “कृपया उस लट्ठे को मत काटिए। उसके भीतर दो जीवित सर्प हैं।”';
    const expected =
        'पार्श्वनाथ शीघ्रता से कमठ के पास पहुँचे और विनम्रता से उसे रोका। उन्होंने कहा, कृपया उस लट्ठे को मत काटिए। उसके भीतर दो जीवित सर्प हैं।';
    expect(ReaderController.sanitizeNarrationText(source), expected);
  });

  test('real Parshvanath Kannada prose keeps every Kannada word', () {
    const source =
        'ಪಾರ್ಶ್ವನಾಥರು ಬೇಗನೆ ಕಮಠನ ಬಳಿಗೆ ಹೋಗಿ ಅವನನ್ನು ಮೃದುವಾಗಿ ತಡೆದರು. “ದಯವಿಟ್ಟು ಆ ದಿಮ್ಮಿಯನ್ನು ಕಡಿಯಬೇಡಿ,” ಎಂದರು. “ಅದರೊಳಗೆ ಎರಡು ಜೀವಂತ ಸರ್ಪಗಳಿವೆ.”';
    const expected =
        'ಪಾರ್ಶ್ವನಾಥರು ಬೇಗನೆ ಕಮಠನ ಬಳಿಗೆ ಹೋಗಿ ಅವನನ್ನು ಮೃದುವಾಗಿ ತಡೆದರು. ದಯವಿಟ್ಟು ಆ ದಿಮ್ಮಿಯನ್ನು ಕಡಿಯಬೇಡಿ, ಎಂದರು. ಅದರೊಳಗೆ ಎರಡು ಜೀವಂತ ಸರ್ಪಗಳಿವೆ.';
    expect(ReaderController.sanitizeNarrationText(source), expected);
  });
}
