import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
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
    'voice ranking prefers enhanced network voice for the active locale',
    () {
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

      expect(selected, {'name': 'en-us-neural-network', 'locale': 'en-US'});
    },
  );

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
}
