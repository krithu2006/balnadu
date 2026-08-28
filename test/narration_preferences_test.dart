import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => SettingsService().init());
  });

  tearDown(Get.reset);

  test('narration preferences default to the established TTS tuning', () {
    final settings = Get.find<SettingsService>();
    expect(
      settings.narrationVoiceGender.value,
      NarrationVoiceGender.systemDefault,
    );
    expect(settings.narrationSpeechRate.value, .50);
    expect(settings.narrationPitch.value, 1.05);
  });

  test('invalid persisted tuning is clamped before speak-time use', () async {
    final profileId = Get.find<ProfileService>().activeProfileId.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(
      ProfileService.scopedKeyFor(profileId, 'settings_narration_speech_rate'),
      5,
    );
    await prefs.setDouble(
      ProfileService.scopedKeyFor(profileId, 'settings_narration_pitch'),
      -2,
    );

    final settings = await SettingsService().init();
    expect(settings.narrationSpeechRate.value, .70);
    expect(settings.narrationPitch.value, .90);
  });

  test(
    'narration preferences persist independently for each profile',
    () async {
      final profiles = Get.find<ProfileService>();
      final settings = Get.find<SettingsService>();
      final firstProfileId = profiles.activeProfileId.value;

      settings.setNarrationVoiceGender(NarrationVoiceGender.female);
      settings.setNarrationSpeechRate(.60);
      settings.setNarrationPitch(1.10);

      final second = await profiles.createProfile(
        name: 'Second',
        avatarId: 'lion',
      );
      expect(second, isNotNull);
      expect(
        settings.narrationVoiceGender.value,
        NarrationVoiceGender.systemDefault,
      );
      expect(settings.narrationSpeechRate.value, .50);
      expect(settings.narrationPitch.value, 1.05);

      settings.setNarrationVoiceGender(NarrationVoiceGender.male);
      settings.setNarrationSpeechRate(.40);
      settings.setNarrationPitch(.95);

      await profiles.switchProfile(firstProfileId);
      expect(settings.narrationVoiceGender.value, NarrationVoiceGender.female);
      expect(settings.narrationSpeechRate.value, .60);
      expect(settings.narrationPitch.value, 1.10);

      await profiles.switchProfile(second!.id);
      expect(settings.narrationVoiceGender.value, NarrationVoiceGender.male);
      expect(settings.narrationSpeechRate.value, .40);
      expect(settings.narrationPitch.value, .95);
    },
  );
}
