import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/firebase_options.dart';

void main() {
  test('release shrinker keeps the dynamically loaded Google Web client ID', () {
    // The app raw/keep.xml overrides dependency files with the same name.
    // GoogleSignInPlugin resolves this string using Resources.getIdentifier.
    final keep = File('android/app/src/main/res/raw/keep.xml').readAsStringSync();
    expect(keep, contains('@string/default_web_client_id'));
    expect(keep, contains('@mipmap/ic_launcher'));
    expect(keep, contains('@drawable/ic_stat_balnadu'));
  });
  late Map<String, dynamic> configuration;
  late Map<String, dynamic> client;

  setUpAll(() {
    configuration =
        jsonDecode(File('android/app/google-services.json').readAsStringSync())
            as Map<String, dynamic>;
    final clients = configuration['client'] as List<dynamic>;
    expect(clients, hasLength(1));
    client = clients.single as Map<String, dynamic>;
  });

  test('Firebase Android registration matches the production app identity', () {
    final project = configuration['project_info'] as Map<String, dynamic>;
    final clientInfo = client['client_info'] as Map<String, dynamic>;
    final androidInfo =
        clientInfo['android_client_info'] as Map<String, dynamic>;

    expect(project['project_id'], 'balnadu-studio');
    expect(androidInfo['package_name'], 'com.balnadu.app');
    expect(
      clientInfo['mobilesdk_app_id'],
      '1:297202746238:android:ffd07c68183700b3a0e92f',
    );
    expect(DefaultFirebaseOptions.android.projectId, project['project_id']);
    expect(
      DefaultFirebaseOptions.android.appId,
      clientInfo['mobilesdk_app_id'],
    );
    expect(
      jsonEncode(configuration),
      isNot(contains('com.example.jain_stories_app')),
    );
  });

  test('configuration supplies Android and Web OAuth clients', () {
    final oauthClients = client['oauth_client'] as List<dynamic>;
    final androidClients = oauthClients
        .cast<Map<String, dynamic>>()
        .where((oauth) => oauth['client_type'] == 1)
        .toList();
    final webClients = oauthClients
        .cast<Map<String, dynamic>>()
        .where((oauth) => oauth['client_type'] == 3)
        .toList();

    expect(androidClients, isNotEmpty);
    expect(webClients, hasLength(1));
    for (final oauth in androidClients) {
      final androidInfo = oauth['android_info'] as Map<String, dynamic>;
      expect(androidInfo['package_name'], 'com.balnadu.app');
      expect(
        androidInfo['certificate_hash'],
        matches(RegExp(r'^[0-9a-f]{40}$')),
      );
    }
    expect(webClients.single['client_id'], isNotEmpty);
  });

  test('Gradle applies Google Services to the production application ID', () {
    final settings = File('android/settings.gradle.kts').readAsStringSync();
    final appGradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(settings, contains('id("com.google.gms.google-services")'));
    expect(appGradle, contains('id("com.google.gms.google-services")'));
    expect(appGradle, contains('applicationId = "com.balnadu.app"'));
    expect(appGradle, contains('namespace = "com.balnadu.app"'));
  });
}
