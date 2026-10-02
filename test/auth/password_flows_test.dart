import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/change_password_dialog.dart';
import 'package:jain_stories_app/widgets/auth/password_reset_dialog.dart';
import 'fake_auth_backend.dart';

const emailAccount = ParentAccount(
  uid: 'A',
  name: 'Parent',
  email: 'Parent@Example.com',
  providerIds: ['password'],
);

void main() {
  late FakeAuthBackend backend;
  late AuthService auth;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
    backend.resolve();
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
    Get.reset();
  });
  void signedIn([ParentAccount account = emailAccount]) =>
      backend.changes.add(account);
  Widget app() => GetMaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: AccountSection(auth: auth),
        ),
      ),
    ),
    builder: (context, child) => AuthGate(auth: auth, child: child!),
  );
  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextFormField),
  );
  Future<void> enter(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(field(key));
    await tester.enterText(field(key), value);
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> openReset(WidgetTester tester) async {
    await tester.pumpWidget(app());
    await tap(tester, 'I already have an account');
    await tap(tester, 'Forgot password?');
  }

  Future<void> openChange(WidgetTester tester) async {
    signedIn();
    await tester.pumpWidget(app());
    await tap(tester, 'Change password');
  }

  Future<void> fillChange(WidgetTester tester) async {
    await enter(tester, 'change_current', ' current password ');
    await enter(tester, 'change_new', ' new password ');
    await enter(tester, 'change_confirm', ' new password ');
  }

  for (final email in ['', '  ', 'broken', 'a@@b.com', 'a b@example.com']) {
    test('reset blocks invalid address "$email" before Firebase', () async {
      expect(await auth.sendPasswordResetEmail(email), isFalse);
      expect(backend.resetCalls, 0);
      expect(auth.error.value, isNotNull);
    });
  }
  for (final code in [
    'user-not-found',
    'invalid-email',
    'network-request-failed',
    'too-many-requests',
    'unknown-error',
  ]) {
    test(
      'reset propagates friendly $code failure, never reports success',
      () async {
        backend.failure = FirebaseAuthException(
          code: code,
          message: 'private SDK details',
        );
        expect(
          await auth.sendPasswordResetEmail('Parent@Example.com'),
          isFalse,
        );
        expect(auth.error.value, isNot(contains('private SDK details')));
        expect(backend.resetCalls, 1);
      },
    );
  }
  test(
    'change validates current, new and confirmation before backend access',
    () async {
      signedIn();
      for (final input in [
        ('', '12345678', '12345678'),
        ('current', 'short', 'short'),
        ('current', '12345678', 'different'),
      ]) {
        expect(
          await auth.changePassword(
            currentPassword: input.$1,
            newPassword: input.$2,
            confirmation: input.$3,
          ),
          isFalse,
        );
      }
      expect(backend.changePasswordCalls, 0);
    },
  );
  test('Google-only and guest cannot call password update', () async {
    for (final account in [
      null,
      const ParentAccount(
        uid: 'G',
        email: 'g@example.com',
        providerIds: ['google.com'],
      ),
    ]) {
      backend.changes.add(account);
      expect(
        await auth.changePassword(
          currentPassword: 'current',
          newPassword: '12345678',
          confirmation: '12345678',
        ),
        isFalse,
      );
    }
    expect(backend.changePasswordCalls, 0);
  });
  test(
    'password change retains UID, account and progress preferences without persisting credentials',
    () async {
      signedIn();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        'profile_profile_1_progress_total_reading_seconds',
        80,
      );
      expect(
        await auth.changePassword(
          currentPassword: ' current ',
          newPassword: ' new password ',
          confirmation: ' new password ',
        ),
        isTrue,
      );
      expect(backend.changedUid, 'A');
      expect(backend.submittedCurrentPassword, ' current ');
      expect(backend.submittedNewPassword, ' new password ');
      expect(auth.account.value, same(emailAccount));
      expect(prefs.getKeys(), {
        'profile_profile_1_progress_total_reading_seconds',
      });
    },
  );
  for (final code in [
    'wrong-password',
    'invalid-credential',
    'requires-recent-login',
    'network-request-failed',
    'too-many-requests',
    'weak-password',
    'unknown-error',
  ]) {
    test('password change maps $code to friendly failure', () async {
      signedIn();
      backend.failure = FirebaseAuthException(
        code: code,
        message: 'private SDK details',
      );
      expect(
        await auth.changePassword(
          currentPassword: 'current',
          newPassword: '12345678',
          confirmation: '12345678',
        ),
        isFalse,
      );
      expect(auth.error.value, isNot(contains('private SDK details')));
      expect(auth.account.value!.uid, 'A');
    });
  }
  test(
    'changing UID during pending update cannot show success for the next account',
    () async {
      signedIn();
      backend.emailPending = Completer<void>();
      final operation = auth.changePassword(
        currentPassword: 'current',
        newPassword: '12345678',
        confirmation: '12345678',
      );
      signedIn(
        const ParentAccount(
          uid: 'B',
          email: 'b@example.com',
          providerIds: ['password'],
        ),
      );
      backend.emailPending!.complete();
      expect(await operation, isFalse);
      expect(auth.error.value, contains('sign in again'));
      expect(auth.account.value!.uid, 'B');
    },
  );

  testWidgets(
    'blank reset opens editable autofocus field and blocks empty submission',
    (tester) async {
      await openReset(tester);
      expect(
        tester.widget<TextFormField>(field('reset_email')).controller!.text,
        isEmpty,
      );
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: field('reset_email'),
                matching: find.byType(TextField),
              ),
            )
            .autofocus,
        isTrue,
      );
      await tap(tester, 'Send reset link');
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(backend.resetCalls, 0);
      await tap(tester, 'Cancel');
      expect(find.byType(PasswordResetDialog), findsNothing);
    },
  );
  testWidgets(
    'reset prefills login address and shows honest themed success after Firebase resolves',
    (tester) async {
      await tester.pumpWidget(app());
      await tap(tester, 'I already have an account');
      await enter(tester, 'auth_email', ' Parent@Example.com ');
      await tap(tester, 'Forgot password?');
      expect(
        tester.widget<TextFormField>(field('reset_email')).controller!.text,
        ' Parent@Example.com ',
      );
      backend.emailPending = Completer<void>();
      await tester.ensureVisible(find.text('Send reset link'));
      await tester.tap(find.text('Send reset link'));
      await tester.pump();
      expect(find.text('Reset link sent'), findsNothing);
      expect(backend.submittedEmail, 'Parent@Example.com');
      await tester.tap(find.text('Send reset link'));
      expect(backend.resetCalls, 1);
      backend.emailPending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Reset link sent'), findsOneWidget);
      expect(find.textContaining('spam folder'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      await tap(tester, 'OK');
      expect(find.text('Welcome back'), findsOneWidget);
      expect(auth.account.value, isNull);
    },
  );
  testWidgets(
    'reset failure stays open with inline friendly error and can retry',
    (tester) async {
      await openReset(tester);
      await enter(tester, 'reset_email', 'parent@example.com');
      backend.failure = FirebaseAuthException(code: 'network-request-failed');
      await tap(tester, 'Send reset link');
      expect(find.text('Reset link sent'), findsNothing);
      expect(find.textContaining("You're offline"), findsWidgets);
      expect(find.byType(SnackBar), findsNothing);
      backend.failure = null;
      await tap(tester, 'Send reset link');
      expect(find.text('Reset link sent'), findsOneWidget);
    },
  );
  testWidgets(
    'password form validates three fields and keeps accessible visibility toggles',
    (tester) async {
      await openChange(tester);
      await tap(tester, 'Update password');
      expect(backend.changePasswordCalls, 0);
      expect(find.text('Enter your current password.'), findsOneWidget);
      await fillChange(tester);
      for (final label in [
        'Current password',
        'New password',
        'Confirm new password',
      ]) {
        final tooltip = 'Show ${label.toLowerCase()}';
        await tester.ensureVisible(find.byTooltip(tooltip));
        await tester.tap(find.byTooltip(tooltip));
        await tester.pump();
        expect(find.byTooltip('Hide ${label.toLowerCase()}'), findsOneWidget);
      }
      await tap(tester, 'Cancel');
      expect(backend.changePasswordCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'password update blocks duplicates and confirms without signing out',
    (tester) async {
      await openChange(tester);
      await fillChange(tester);
      backend.emailPending = Completer<void>();
      await tester.ensureVisible(find.text('Update password'));
      await tester.tap(find.text('Update password'));
      await tester.pump();
      await tester.tap(find.text('Update password'));
      expect(backend.changePasswordCalls, 1);
      expect(find.text('Password changed'), findsNothing);
      backend.emailPending!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ChangePasswordDialog), findsNothing);
      expect(find.text('Password changed'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(auth.account.value!.uid, 'A');
      expect(backend.signOutCalls, 0);
      await tap(tester, 'Done');
    },
  );
  testWidgets('wrong current password remains in the form with clear error', (
    tester,
  ) async {
    await openChange(tester);
    await fillChange(tester);
    backend.failure = FirebaseAuthException(code: 'wrong-password');
    await tap(tester, 'Update password');
    expect(find.byType(ChangePasswordDialog), findsOneWidget);
    expect(find.textContaining('current password is incorrect'), findsWidgets);
    expect(find.text('Password changed'), findsNothing);
    await tap(tester, 'Cancel');
    expect(auth.error.value, isNull);
  });
  for (final providers in [
    <String>[],
    ['google.com'],
    ['password'],
    ['google.com', 'password'],
  ]) {
    testWidgets(
      'Settings gates Change password by actual providers $providers',
      (tester) async {
        signedIn(
          ParentAccount(
            uid: 'A',
            email: 'parent@example.com',
            providerIds: providers,
          ),
        );
        await tester.pumpWidget(app());
        expect(
          find.text('Change password'),
          providers.contains('password') ? findsOneWidget : findsNothing,
        );
        expect(find.text('Sign out'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
