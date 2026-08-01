import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReaderTextSize { small, medium, large }

extension ReaderTextSizeMetrics on ReaderTextSize {
  /// Absolute body font size in the Story Reader. Deliberately absolute
  /// rather than a multiplier — the old 0.85/1.0/1.2 scale produced a
  /// 15→21pt spread that was easy to miss at a glance.
  double get bodySize => switch (this) {
        ReaderTextSize.small => 14,
        ReaderTextSize.medium => 18,
        ReaderTextSize.large => 24,
      };

  /// Scene-title size, kept a step above the body at every setting.
  double get titleSize => switch (this) {
        ReaderTextSize.small => 19,
        ReaderTextSize.medium => 24,
        ReaderTextSize.large => 30,
      };
}

/// App-wide preferences (as opposed to [ProgressService], which tracks
/// earned progress). Backed by SharedPreferences so they survive a restart.
class SettingsService extends GetxService {
  static const _keyTextSize = 'settings_text_size';
  static const _keyAudioNarration = 'settings_audio_narration';
  static const _keyAutoplay = 'settings_autoplay_narration';
  static const _keyBackgroundMusic = 'settings_background_music';

  late SharedPreferences _prefs;

  final Rx<ReaderTextSize> textSize = ReaderTextSize.medium.obs;
  final RxBool audioNarrationEnabled = true.obs;
  final RxBool autoplayNarration = false.obs;
  final RxBool backgroundMusicEnabled = false.obs;

  Future<SettingsService> init() async {
    _prefs = await SharedPreferences.getInstance();
    final storedSize = _prefs.getString(_keyTextSize);
    textSize.value = ReaderTextSize.values.firstWhere(
      (s) => s.name == storedSize,
      orElse: () => ReaderTextSize.medium,
    );
    audioNarrationEnabled.value = _prefs.getBool(_keyAudioNarration) ?? true;
    autoplayNarration.value = _prefs.getBool(_keyAutoplay) ?? false;
    backgroundMusicEnabled.value = _prefs.getBool(_keyBackgroundMusic) ?? false;
    return this;
  }

  void setTextSize(ReaderTextSize size) {
    textSize.value = size;
    _prefs.setString(_keyTextSize, size.name);
  }

  void setAudioNarrationEnabled(bool value) {
    audioNarrationEnabled.value = value;
    _prefs.setBool(_keyAudioNarration, value);
    if (!value && autoplayNarration.value) {
      // Autoplay doesn't make sense with narration off.
      setAutoplayNarration(false);
    }
  }

  void setAutoplayNarration(bool value) {
    autoplayNarration.value = value;
    _prefs.setBool(_keyAutoplay, value);
  }

  void setBackgroundMusicEnabled(bool value) {
    backgroundMusicEnabled.value = value;
    _prefs.setBool(_keyBackgroundMusic, value);
  }
}
