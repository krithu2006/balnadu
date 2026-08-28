import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';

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
}
