import 'package:get/get.dart';
import '../data/auth_translations.dart';

/// Uses the app's GetX translations. The fallback also supports startup and
/// service tests before GetMaterialApp has installed the translation tables.
String authText(String key, [Map<String, String> parameters = const {}]) {
  var result = key.trParams(parameters);
  if (result == key) {
    final table = switch (Get.locale?.languageCode) {
      'hi' => authHindi,
      'kn' => authKannada,
      _ => authEnglish,
    };
    result = table[key] ?? key;
    for (final entry in parameters.entries) {
      result = result.replaceAll('@${entry.key}', entry.value);
    }
  }
  return result;
}

/// Re-resolves existing feedback when the language changes while it is open.
String authMessage(String message) {
  for (final table in [authEnglish, authHindi, authKannada]) {
    for (final entry in table.entries) {
      if (entry.value == message) return authText(entry.key);
    }
  }
  return message;
}
