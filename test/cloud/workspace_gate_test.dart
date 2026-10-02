import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:jain_stories_app/services/cloud_sync_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'cloud_sync_test.dart' show setup;

class _SavingReader extends StatefulWidget {
  const _SavingReader();
  @override
  State<_SavingReader> createState() => _SavingReaderState();
}

class _SavingReaderState extends State<_SavingReader> {
  @override
  void dispose() {
    Get.find<ProgressService>().saveReaderPosition('bahubali', 4);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('Account reader');
}

void main() {
  tearDown(() => Get.reset());
  testWidgets(
    'real builder tears down old reader before loading guest working keys',
    (tester) async {
      final h = (await tester.runAsync(setup))!;
      await tester.runAsync(h.login);
      await Get.delete<CloudSyncService>(force: true);
      final sync = Get.put(
        CloudSyncService(
          auth: h.auth,
          repository: h.repo,
          local: h.local,
          debounce: const Duration(hours: 1),
          beforeSpaceSwitch: () => WidgetsBinding.instance.endOfFrame,
        ).init(),
      );
      await tester.pumpWidget(
        GetMaterialApp(
          home: const Scaffold(body: _SavingReader()),
          builder: (context, child) => AuthGate(auth: h.auth, child: child!),
        ),
      );
      await tester.runAsync(h.flush);
      await tester.pumpAndSettle();
      expect(find.text('Account reader'), findsOneWidget);
      await tester.runAsync(() async {
        await h.auth.signOut();
        await h.auth.continueAsGuest();
      });
      // Gate displays loading for a frame, disposing the old reader before
      // the coordinator switches the shared working keys to guest.
      await tester.pump();
      await tester.runAsync(h.flush);
      await tester.pumpAndSettle();
      expect(sync.contextReady.value, isTrue);
      expect(h.progress.readerPositions, isEmpty);
      expect(h.local.owner, isNull);
      expect(
        h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
        contains('bahubali'),
      );
      expect(
        h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
        contains('cloud_sync_dirty":true'),
      );
      await tester.runAsync(h.auth.signOut);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'guest Settings exposes existing email and Google entry screens',
    (tester) async {
      final h = (await tester.runAsync(setup))!;
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: AccountSection(auth: h.auth)),
          ),
        ),
      );
      await tester.ensureVisible(find.text('More sign-in options'));
      await tester.tap(find.text('More sign-in options'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('I already have an account'));
      await tester.tap(find.text('I already have an account'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'failed workspace hides the previous account and offers safe retry',
    (tester) async {
      final h = (await tester.runAsync(setup))!;
      await tester.runAsync(h.login);
      h.progress.setChildName('Private A');
      await tester.runAsync(h.flush);
      await h.prefs.setString(
        PreferencesAccountStore.cacheKey('B'),
        '{"cloud_sync_local_owner":"A"}',
      );
      h.backend.changes.add(const ParentAccount(uid: 'B'));
      await tester.runAsync(h.settled);
      await tester.pumpWidget(
        GetMaterialApp(
          home: const Scaffold(body: Text('Private account app')),
          builder: (context, child) => AuthGate(auth: h.auth, child: child!),
        ),
      );
      expect(find.text('Private account app'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(h.sync.contextReady.value, isFalse);
      await h.prefs.remove(PreferencesAccountStore.cacheKey('B'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Try again'));
        await h.settled();
      });
      await tester.pumpAndSettle();
      expect(find.text('Private account app'), findsOneWidget);
      expect(h.progress.childName.value, isEmpty);
      expect(h.local.owner, 'B');
      expect(
        h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
        contains('Private A'),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Settings retry sync invokes the coordinator and clears failed status',
    (tester) async {
      final h = (await tester.runAsync(setup))!;
      await tester.runAsync(h.login);
      h.repo.fail = true;
      h.progress.saveReaderPosition('bahubali', 2);
      await tester.runAsync(h.push);
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: AccountSection(auth: h.auth)),
          ),
        ),
      );
      expect(find.text('Sync failed'), findsOneWidget);
      h.repo.fail = false;
      await tester.ensureVisible(find.text('Retry sync'));
      await tester.tap(find.text('Retry sync'));
      await tester.runAsync(h.flush);
      await tester.pumpAndSettle();
      expect(find.text('Synced'), findsOneWidget);
      expect(h.repo.writes.length, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
