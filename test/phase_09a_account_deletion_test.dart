import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/account_deletion_client.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/phase_03a_reader_review_test.dart' show capture, root;
import 'auth/fake_auth_backend.dart';
import 'phase_06a_notifications_ui_test.dart' show mount, frames;

class _ReviewOwner extends FakeAuthBackend
    implements AccountDeletionAuthBackend {
  int reauthentications = 0;
  bool verificationFails = false;

  @override
  Future<void> reauthenticateParent({
    required String uid,
    String? password,
  }) async {
    reauthentications++;
    expect(uid, 'synthetic-account');
    expect(password, isNotEmpty);
    if (verificationFails) throw StateError('Owner verification failed');
  }

  @override
  Future<String?> freshDeletionToken(String uid) async => 'synthetic-id-token';
}

void main() {
  setUp(loadFonts);
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  tearDown(Get.reset);

  testWidgets(
    'account deletion cancels, requires fresh verification and reports only confirmed requests',
    (tester) async {
      final owner = _ReviewOwner()
        ..initialAccount = const ParentAccount(
          uid: 'synthetic-account',
          name: 'Review parent',
          email: 'parent@example.test',
          providerIds: ['password'],
        );
      final boundary = GlobalKey();
      late AuthService auth;
      await mount(
        tester,
        boundary: boundary,
        seed: (_, _) async {
          auth = Get.put(AuthService(backend: owner));
          await auth.init();
          owner.resolve();
        },
      );
      Completer<http.Response>? pending;
      var requests = 0;
      String? receipt;
      final client = AccountDeletionClient(
        Uri.https('example.test', '/deletion'),
        createClient: () => MockClient((request) async {
          final payload = jsonDecode(request.body) as Map;
          if (payload['confirm'] != true) {
            expect(request.headers['Authorization'], isNull);
            expect(payload['receipt'], receipt);
            return http.Response('{"state":"completed"}', 200);
          }
          requests++;
          expect(request.headers['Authorization'], 'Bearer synthetic-id-token');
          expect(payload['receipt'], matches(r'^[A-Za-z0-9_-]{43}$'));
          receipt ??= payload['receipt'] as String;
          expect(payload['receipt'], receipt);
          return pending == null
              ? http.Response('{"state":"unavailable"}', 503)
              : await pending.future;
        }),
      );
      Get.to<void>(() => SettingsScreen(deletionClient: client));
      await frames(tester, 650);
      Future<void> still(String name) async {
        if (root.isNotEmpty) {
          await capture(tester, boundary, 'screenshots/deletion-$name.png');
        }
      }

      final row = find.byKey(const ValueKey('settings_delete_account'));
      await tester.scrollUntilVisible(row, 240);
      await frames(tester);
      await still('entry');
      await tester.tap(row);
      await frames(tester);
      await still('confirmation');
      await tester.tap(find.text('Cancel').hitTestable());
      await frames(tester);
      expect(owner.reauthentications, 0);
      expect(requests, 0);

      Future<void> confirm() async {
        await tester.ensureVisible(row);
        await tester.tap(row);
        await frames(tester);
        await tester.enterText(
          find.byType(TextField).last,
          'synthetic-password',
        );
        await tester.tap(
          find.text('Verify and request deletion').hitTestable(),
        );
        await frames(tester);
      }

      owner.verificationFails = true;
      await confirm();
      expect(owner.reauthentications, 1);
      expect(requests, 0);
      expect(find.textContaining('could not confirm'), findsOneWidget);
      await still('verification-failure');
      await frames(tester, 4500);

      owner.verificationFails = false;
      await confirm();
      expect(requests, 1);
      expect(auth.account.value?.uid, 'synthetic-account');
      expect(find.textContaining('could not confirm'), findsOneWidget);
      await still('retryable-failure');
      await frames(tester, 4500);

      pending = Completer<http.Response>();
      await confirm();
      expect(requests, 2);
      expect(
        find.textContaining('Recovering the deletion request'),
        findsOneWidget,
      );
      await still('recovery');
      pending.complete(http.Response('{"state":"pending"}', 202));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(requests, 2);
      expect(owner.signOutCalls, 1);
      expect(
        (await SharedPreferences.getInstance()).getStringList(
          'account_deletion_local_cleanup_v1',
        ),
        isNull,
      );
      expect(find.textContaining('Deletion requested'), findsOneWidget);
      await still('accepted-pending');
      await frames(tester, 4500);
      final receiptAction = find.byKey(
        const ValueKey('settings_deletion_receipt'),
      );
      await tester.ensureVisible(receiptAction);
      await tester.tap(receiptAction);
      await frames(tester);
      await tester.pumpAndSettle();
      expect(auth.account.value, isNull);
      expect(
        find.textContaining('linked cloud data deletion was confirmed'),
        findsOneWidget,
      );
      await still('signed-out-receipt-completed');
      expect(tester.takeException(), isNull);
    },
  );
}
