import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:jain_stories_app/services/narration_configuration.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');
  final calls = <MethodCall>[];
  var voices = <Map<String, String>>[];
  var acceptsVoice = true;
  var acceptsLanguage = true;
  setUp(() {
    calls.clear();
    acceptsVoice = acceptsLanguage = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'getVoices') return voices;
          if (call.method == 'setVoice') return acceptsVoice ? 1 : 0;
          if (call.method == 'setLanguage') return acceptsLanguage ? 1 : 0;
          return 1;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  for (final locale in ['en-US', 'hi-IN', 'kn-IN']) {
    test(
      '$locale uses distinct available male/female voices and current tuning',
      () async {
        voices = [
          {'name': '$locale-voice-a', 'locale': locale, 'gender': 'male'},
          {'name': '$locale-voice-b', 'locale': locale, 'gender': 'female'},
        ];
        final tts = FlutterTts();
        for (final gender in NarrationVoiceGender.values) {
          calls.clear();
          final result = await NarrationConfiguration.apply(
            tts,
            locale: locale,
            gender: gender,
            speechRate: .6,
            pitch: 1.1,
          );
          expect(result.canSpeak, isTrue);
          expect(result.matchesPreference, isTrue);
          expect(calls.map((c) => c.method), [
            'getVoices',
            'setLanguage',
            'setVoice',
            'setSpeechRate',
            'setPitch',
            'setVolume',
          ]);
          expect(calls[2].arguments, {
            'name':
                '$locale-voice-${gender == NarrationVoiceGender.male ? 'a' : 'b'}',
            'locale': locale,
          });
          expect(calls[3].arguments, .6);
          expect(calls[4].arguments, 1.1);
        }
      },
    );
  }
  for (final gender in NarrationVoiceGender.values) {
    test(
      '${gender.name} is not claimed when engine gender is unknown or rejected',
      () async {
        voices = [
          {'name': 'en-us-x-tpf-local', 'locale': 'en-US'},
        ];
        final tts = FlutterTts();
        var result = await NarrationConfiguration.apply(
          tts,
          locale: 'en-US',
          gender: gender,
          speechRate: .5,
          pitch: 1.05,
        );
        expect(result.canSpeak, isTrue);
        expect(result.matchesPreference, isFalse);
        voices.first['gender'] = gender.name;
        acceptsVoice = false;
        result = await NarrationConfiguration.apply(
          tts,
          locale: 'en-US',
          gender: gender,
          speechRate: .5,
          pitch: 1.05,
        );
        expect(result.canSpeak, isTrue);
        expect(result.matchesPreference, isFalse);
      },
    );
  }
  test(
    'voice inventory is resolved again after language or engine changes',
    () async {
      final tts = FlutterTts();
      voices = [
        {'name': 'old', 'locale': 'en-US', 'gender': 'male'},
      ];
      await NarrationConfiguration.apply(
        tts,
        locale: 'en-US',
        gender: NarrationVoiceGender.male,
        speechRate: .4,
        pitch: .95,
      );
      voices = [
        {'name': 'new', 'locale': 'hi-IN', 'gender': 'male'},
      ];
      final result = await NarrationConfiguration.apply(
        tts,
        locale: 'hi-IN',
        gender: NarrationVoiceGender.male,
        speechRate: .4,
        pitch: .95,
      );
      expect(result.matchesPreference, isTrue);
      expect(calls.where((c) => c.method == 'setVoice').last.arguments, {
        'name': 'new',
        'locale': 'hi-IN',
      });
      expect(
        calls.where((c) => c.method == 'setSpeechRate').last.arguments,
        .4,
      );
      expect(calls.where((c) => c.method == 'setPitch').last.arguments, .95);
    },
  );
  test('unknown language refuses stale engine voice', () async {
    voices = [
      {'name': 'english', 'locale': 'en-US'},
    ];
    acceptsLanguage = false;
    final result = await NarrationConfiguration.apply(
      FlutterTts(),
      locale: 'kn-IN',
      gender: NarrationVoiceGender.male,
      speechRate: .5,
      pitch: 1.05,
    );
    expect(result.canSpeak, isFalse);
    expect(calls.where((c) => c.method == 'setVoice'), isEmpty);
  });
  test('ranking is stable, locale-first, and skips uninstalled voices', () {
    const inventory = [
      {'name': 'zeta', 'locale': 'en-US'},
      {'name': 'alpha', 'locale': 'en-US'},
      {'name': 'foreign-premium', 'locale': 'en-GB', 'quality': 'premium'},
      {'name': 'absent', 'locale': 'en-US', 'features': 'notInstalled'},
    ];
    for (final list in [inventory, inventory.reversed]) {
      expect(
        NarrationConfiguration.voiceSelectionFor(list, 'en-US')?.voice['name'],
        'alpha',
      );
    }
  });
}
