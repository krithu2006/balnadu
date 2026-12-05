import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/local_mutation_lock.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/fake_auth_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProfileService profiles;
  late AuthService auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    profiles = await Get.putAsync(() => ProfileService().init());
    auth = Get.put(AuthService(backend: FakeAuthBackend()));
    auth.resolved.value = true;
    auth.guest.value = true;
  });

  tearDown(Get.reset);

  test(
    'queued switch and child creation retain the requesting workspace',
    () async {
      final first = profiles.activeProfileId.value;
      final sibling = (await profiles.createProfile(
        name: 'Sibling',
        avatarId: 'cat',
      ))!;
      final release = Completer<void>();
      final blocked = LocalMutationLock.run(() => release.future);
      final switchRequest = profiles.switchProfile(first);
      final createRequest = profiles.createProfile(
        name: 'Queued',
        avatarId: 'rabbit',
      );
      auth.account.value = const ParentAccount(uid: 'incoming-family');
      auth.guest.value = false;
      release.complete();

      await blocked;
      await switchRequest;
      expect(await createRequest, isNull);
      expect(
        profiles.profiles.map((item) => item.name),
        isNot(contains('Queued')),
      );
      expect(profiles.activeProfileId.value, sibling.id);
    },
  );

  test('concurrent creation respects the existing profile cap', () async {
    await Future.wait([
      for (var index = 0; index < ProfileService.maxProfiles; index++)
        profiles.createProfile(name: 'Synthetic child $index', avatarId: 'cat'),
    ]);
    expect(profiles.profiles, hasLength(ProfileService.maxProfiles));
    expect(
      profiles.profiles.map((profile) => profile.id).toSet(),
      hasLength(ProfileService.maxProfiles),
    );
    expect(profiles.activeProfile, profiles.profiles.last);
  });
}
