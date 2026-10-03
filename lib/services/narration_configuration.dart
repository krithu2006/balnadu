import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'settings_service.dart';

/// Device voice IDs are resolved from the current inventory, never persisted.
/// Android 4.2.5 exposes no gender field: unknown names must remain unconfirmed.
class NarrationConfiguration {
  static Future<NarrationSetup> apply(
    FlutterTts tts, {
    required String locale,
    required NarrationVoiceGender gender,
    required double speechRate,
    required double pitch,
    bool isWeb = kIsWeb,
    bool Function()? isCurrent,
  }) async {
    bool current() => isCurrent?.call() ?? true;
    NarrationVoiceSelection? selection;
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        final voices = await tts.getVoices.timeout(
          const Duration(milliseconds: 900),
        );
        if (!current()) return const NarrationSetup();
        if (voices is Iterable && voices.isNotEmpty) {
          selection = voiceSelectionFor(
            voices,
            locale,
            genderPreference: gender,
          );
          break;
        }
        if (attempt < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      }
    } catch (error) {
      debugPrint('Narration voice inventory unavailable: $error');
    }
    if (!current()) return const NarrationSetup();
    var languageAccepted = false;
    try {
      final result = await tts.setLanguage(locale);
      languageAccepted = !isWeb && (result == 1 || result == true);
    } catch (_) {
      /* A matching voice may still configure the language. */
    }
    if (!current()) return const NarrationSetup();
    var voiceAccepted = false;
    if (selection != null) {
      try {
        final result = await tts.setVoice(selection.voice);
        voiceAccepted =
            result == 1 || result == true || (isWeb && result == null);
      } catch (error) {
        debugPrint('Narration voice rejected: $error');
      }
    }
    if (!current()) return const NarrationSetup();
    if (!languageAccepted && !voiceAccepted) return const NarrationSetup();
    await tts.setSpeechRate(speechRateForPlatform(speechRate, isWeb: isWeb));
    if (!current()) return const NarrationSetup();
    await tts.setPitch(pitch.clamp(.90, 1.20));
    if (!current()) return const NarrationSetup();
    await tts.setVolume(1);
    return NarrationSetup(
      canSpeak: current(),
      selectedVoice: voiceAccepted,
      matchesPreference:
          voiceAccepted && (selection?.matchesGenderPreference ?? false),
    );
  }

  static NarrationVoiceSelection? voiceSelectionFor(
    Iterable<dynamic> rawVoices,
    String locale, {
    NarrationVoiceGender? genderPreference,
  }) {
    final target = _normalizeTtsLocale(locale);
    final targetLanguage = target.split('-').first;
    Map<String, String>? best;
    Map<String, String>? bestGenderMatch;
    var bestScore = -100000;
    var bestGenderScore = -100000;

    final ordered = rawVoices.whereType<Map>().toList()
      ..sort(
        (a, b) => '${a['locale']}:${a['name']}'.compareTo(
          '${b['locale']}:${b['name']}',
        ),
      );
    for (final raw in ordered) {
      final name = raw['name']?.toString();
      final voiceLocale = raw['locale']?.toString();
      if (name == null || name.isEmpty || voiceLocale == null) continue;
      if (raw['features'].toString().contains('notInstalled')) continue;
      final normalizedLocale = _normalizeTtsLocale(voiceLocale);
      if (normalizedLocale.split('-').first != targetLanguage) continue;

      final values = <String, String>{
        for (final entry in raw.entries)
          if (entry.key != null && entry.value != null)
            entry.key.toString(): entry.value.toString(),
      };
      final searchable =
          '${values['name']} ${values['quality']} '
                  '${values['features']}'
              .toLowerCase();
      var score = normalizedLocale == target ? 1000 : 0;
      score += switch (values['quality']?.toLowerCase()) {
        'very high' || 'premium' => 70,
        'high' || 'enhanced' => 50,
        'normal' || 'default' => 20,
        'low' => -10,
        'very low' => -25,
        _ => 0,
      };
      // A network-required voice can disappear or stall after selection. A
      // locally installed voice is the reliable default for read-aloud; a
      // network voice remains eligible only when no stronger local match is
      // available.
      final networkRequired =
          values['network_required'] == '1' ||
          values['network_required']?.toLowerCase() == 'true';
      score += networkRequired ? -100 : 150;
      score += switch (values['latency']?.toLowerCase()) {
        'very low' => 30,
        'low' => 20,
        'normal' => 5,
        'high' => -20,
        'very high' => -35,
        _ => 0,
      };
      if (searchable.contains('premium')) score += 65;
      if (searchable.contains('enhanced')) score += 55;
      if (searchable.contains('neural') || searchable.contains('wavenet')) {
        score += 60;
      }
      if (searchable.contains('network')) score -= 35;
      if (searchable.contains('natural')) score += 35;
      final genderHint = _voiceGenderHint(values, searchable);
      if (genderPreference != null && genderHint != null) {
        score += genderHint == genderPreference ? 110 : -90;
      }
      if (searchable.contains('compact') || searchable.contains('very low')) {
        score -= 25;
      }

      if (score > bestScore) {
        bestScore = score;
        best = {'name': name, 'locale': voiceLocale};
      }
      if (genderPreference != null &&
          genderHint == genderPreference &&
          score > bestGenderScore) {
        bestGenderScore = score;
        bestGenderMatch = {'name': name, 'locale': voiceLocale};
      }
    }
    final selected = bestGenderMatch ?? best;
    if (selected == null) return null;
    return NarrationVoiceSelection(
      voice: selected,
      matchesGenderPreference:
          genderPreference == null || bestGenderMatch != null,
    );
  }

  static String _normalizeTtsLocale(String locale) =>
      locale.replaceAll('_', '-').toLowerCase();

  /// flutter_tts forwards rate directly to Web Speech, whose normal speed is
  /// 1.0. Native flutter_tts engines use the package's established 0–1 scale,
  /// where 0.5 is the normal baseline exposed by Settings.
  static double speechRateForPlatform(
    double savedRate, {
    required bool isWeb,
  }) => isWeb ? (savedRate * 2).clamp(.7, 1.4) : savedRate.clamp(.35, .70);

  static NarrationVoiceGender? _voiceGenderHint(
    Map<String, String> values,
    String searchable,
  ) {
    final metadata = values['gender']?.toLowerCase();
    if (metadata == 'female') return NarrationVoiceGender.female;
    if (metadata == 'male') return NarrationVoiceGender.male;
    if (searchable.contains('female') ||
        searchable.contains('woman') ||
        searchable.contains('feminine') ||
        RegExp(
          r'\b(samantha|victoria|ava|allison|susan|karen|moira|tessa|veena|lekha|zira|hazel)\b',
        ).hasMatch(searchable)) {
      return NarrationVoiceGender.female;
    }
    if (RegExp(r'(^|[-_ .])male($|[-_ .])').hasMatch(searchable) ||
        searchable.contains('man voice') ||
        searchable.contains('masculine')) {
      return NarrationVoiceGender.male;
    }
    return null;
  }
}

class NarrationSetup {
  final bool canSpeak;
  final bool selectedVoice;
  final bool matchesPreference;
  const NarrationSetup({
    this.canSpeak = false,
    this.selectedVoice = false,
    this.matchesPreference = false,
  });
}

class NarrationVoiceSelection {
  final Map<String, String> voice;
  final bool matchesGenderPreference;

  const NarrationVoiceSelection({
    required this.voice,
    required this.matchesGenderPreference,
  });

  @override
  String toString() =>
      'NarrationVoiceSelection(voice: $voice, matchesGenderPreference: '
      '$matchesGenderPreference)';
}
