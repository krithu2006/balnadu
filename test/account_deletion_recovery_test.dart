import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jain_stories_app/services/account_deletion_client.dart';
import 'package:jain_stories_app/services/account_deletion_journal.dart';
import 'package:jain_stories_app/services/avatar_photo_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'only fresh server recovery releases an unsuccessful submission',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({
        'account_deletion_request_v2_owner':
            'prepared:${DateTime.now().millisecondsSinceEpoch}',
      });
      final prefs = await SharedPreferences.getInstance();
      final journal = AccountDeletionJournal(prefs);
      expect(journal.blocksSync('owner'), isFalse);
      var response = http.Response('{"state":"verification-required"}', 403);
      final client = AccountDeletionClient(
        Uri.https('example.test', '/delete'),
        createClient: () => MockClient((_) async => response),
      );
      expect(
        await journal.submit('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      expect(journal.blocksSync('owner'), isTrue);
      const storage = FlutterSecureStorage();
      await storage.delete(key: 'account_deletion_request_v2_owner');
      final restarted = AccountDeletionJournal(prefs);
      expect(
        await restarted.check('owner', client),
        DeletionRequestState.unconfirmed,
      );
      expect(
        await restarted.recover('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      expect(restarted.blocksSync('owner'), isTrue);
      response = http.Response('{"state":"no-request"}', 200);
      expect(
        await restarted.recover('owner', 'synthetic', client),
        DeletionRequestState.noRequest,
      );
      expect(restarted.blocksSync('owner'), isFalse);
    },
  );

  test(
    'receipt retention allows acceptance lag and expiry never clears an accepted job',
    () async {
      const key = 'account_deletion_request_v2_owner';
      FlutterSecureStorage.setMockInitialValues({key: 'synthetic-receipt'});
      SharedPreferences.setMockInitialValues({
        key:
            'accepted:${DateTime.now().subtract(const Duration(days: 7, minutes: 1)).millisecondsSinceEpoch}',
        'account_deletion_local_cleanup_v1': ['owner'],
      });
      final journal = AccountDeletionJournal(
        await SharedPreferences.getInstance(),
      );
      await journal.pruneExpiredCredentials();
      var requests = 0;
      final client = AccountDeletionClient(
        Uri.https('example.test', '/delete'),
        createClient: () => MockClient((_) async {
          requests++;
          return http.Response('{"state":"unavailable"}', 404);
        }),
      );
      expect(
        await journal.check('owner', client),
        DeletionRequestState.unconfirmed,
      );
      expect(requests, 1);
      expect(journal.blocksSync('owner'), isTrue);
      expect(journal.localCleanupPending('owner'), isTrue);
    },
  );

  test(
    'concurrent checks and recovery cannot overtake in-flight submission',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({});
      final journal = AccountDeletionJournal(
        await SharedPreferences.getInstance(),
      );
      final entered = Completer<void>();
      final reply = Completer<http.Response>();
      final client = AccountDeletionClient(
        Uri.https('example.test', '/delete'),
        createClient: () => MockClient((_) {
          entered.complete();
          return reply.future;
        }),
      );
      final submission = journal.submit('owner', 'synthetic', client);
      await entered.future;
      expect(
        await journal.check('owner', client),
        DeletionRequestState.unconfirmed,
      );
      expect(
        await journal.recover('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      expect(
        await journal.submit('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      reply.complete(http.Response('{"state":"pending"}', 202));
      expect(await submission, DeletionRequestState.pending);
      expect(journal.phase('owner'), DeletionPhase.accepted);
    },
  );

  test(
    'ambiguous submission survives restart and confirms by receipt without Auth',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({
        PreferencesAccountStore.cacheKey('owner'): '{}',
        PreferencesAccountStore.cacheKey('other'): '{}',
        PreferencesAccountStore.cacheKey(null): '{}',
      });
      final prefs = await SharedPreferences.getInstance();
      String? credential;
      final client = AccountDeletionClient(
        Uri.https('example.test', '/deletion'),
        createClient: () => MockClient((request) async {
          final body = jsonDecode(request.body) as Map;
          if (body['confirm'] == true) {
            expect(
              AccountDeletionJournal(prefs).phase('owner'),
              DeletionPhase.submitted,
            );
            credential ??= body['receipt'] as String;
            expect(body['receipt'], credential);
            throw http.ClientException('connection ended after submission');
          }
          expect(request.headers, isNot(contains('Authorization')));
          expect(body, {'receipt': credential});
          return http.Response('{"state":"completed"}', 200);
        }),
      );
      expect(
        await AccountDeletionJournal(
          prefs,
        ).submit('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      final restarted = AccountDeletionJournal(prefs);
      expect(restarted.blocksSync('owner'), isTrue);
      expect(restarted.blocksSync('other'), isFalse);
      expect(
        await restarted.submit('owner', 'synthetic', client),
        DeletionRequestState.unconfirmed,
      );
      expect(
        await restarted.check('owner', client),
        DeletionRequestState.completed,
      );
      expect(restarted.phase('owner'), DeletionPhase.completed);
      expect(
        prefs.containsKey(PreferencesAccountStore.cacheKey('owner')),
        isFalse,
      );
      expect(
        prefs.containsKey(PreferencesAccountStore.cacheKey('other')),
        isTrue,
      );
      expect(prefs.containsKey(PreferencesAccountStore.cacheKey(null)), isTrue);
      expect(
        prefs.getKeys().where(
          (key) => prefs.get(key).toString().contains(credential!),
        ),
        isEmpty,
      );
    },
  );

  test(
    'avatar cleanup deletes only a generated filename inside its owned directory',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'balnadu_avatar_test_',
      );
      addTearDown(() => root.delete(recursive: true));
      final avatars = await Directory.fromUri(
        root.uri.resolve('avatars/'),
      ).create();
      final owned = await File.fromUri(
        avatars.uri.resolve('avatar_123.jpg'),
      ).writeAsString('owned');
      final external = await File.fromUri(
        root.uri.resolve('avatar_123.jpg'),
      ).writeAsString('outside');
      final unrelated = await File.fromUri(
        avatars.uri.resolve('family.jpg'),
      ).writeAsString('outside scope');
      await AvatarPhotoService.deleteOwnedPhoto(external.path, documents: root);
      await AvatarPhotoService.deleteOwnedPhoto(
        unrelated.path,
        documents: root,
      );
      await AvatarPhotoService.deleteOwnedPhoto(owned.path, documents: root);
      await AvatarPhotoService.deleteOwnedPhoto(owned.path, documents: root);
      expect(await owned.exists(), isFalse);
      expect(await external.exists(), isTrue);
      expect(await unrelated.exists(), isTrue);
    },
  );

  test(
    'local cleanup resumes even after server completion was saved',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final cache = PreferencesAccountStore.cacheKey('owner');
      SharedPreferences.setMockInitialValues({
        cache: 'interrupted-invalid-cache',
        PreferencesAccountStore.cacheKey(null): '{}',
      });
      final prefs = await SharedPreferences.getInstance();
      final client = AccountDeletionClient(
        Uri.https('example.test', '/deletion'),
        createClient: () => MockClient(
          (_) async => http.Response('{"state":"completed"}', 200),
        ),
      );
      expect(
        await AccountDeletionJournal(prefs).submit('owner', 'token', client),
        DeletionRequestState.completed,
      );
      final resumed = AccountDeletionJournal(prefs);
      expect(resumed.phase('owner'), DeletionPhase.completed);
      expect(resumed.localCleanupPending('owner'), isTrue);
      await prefs.setString(cache, '{}');
      expect(
        await resumed.check('owner', client),
        DeletionRequestState.completed,
      );
      expect(resumed.localCleanupPending('owner'), isFalse);
      expect(prefs.containsKey(cache), isFalse);
      expect(prefs.containsKey(PreferencesAccountStore.cacheKey(null)), isTrue);
    },
  );
  test(
    'abandoned share cleanup preserves detached and unexpected files',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'balnadu_export_test_',
      );
      addTearDown(() => root.delete(recursive: true));
      final stale = await root.createTemp('balnadu_share_');
      await File.fromUri(
        stale.uri.resolve('Balnadu_Backup_2026-01-01.json'),
      ).writeAsString('{}');
      final mixed = await root.createTemp('balnadu_share_');
      final unrelated = await File.fromUri(
        mixed.uri.resolve('keep.txt'),
      ).writeAsString('mine');
      final exported = await File.fromUri(
        root.uri.resolve('Balnadu_Backup_2026-01-01.json'),
      ).writeAsString('{}');
      await cleanAbandonedBackupShares(
        temporaryDirectory: root,
        now: DateTime.now().add(const Duration(days: 2)),
      );
      expect(await stale.exists(), isFalse);
      expect(await unrelated.exists(), isTrue);
      expect(await exported.exists(), isTrue);
    },
  );
}
