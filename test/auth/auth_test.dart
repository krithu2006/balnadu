import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import 'fake_auth_backend.dart';

void main() {
  late FakeAuthBackend backend;
  late AuthService auth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
  });

  Widget app() => MaterialApp(
    home: AuthGate(
      auth: auth,
      child: const Scaffold(body: Text('Local child startup')),
    ),
  );

  Future<void> openReturningParent(WidgetTester tester) async {
    await tester.ensureVisible(find.text('I already have an account'));
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
  }

  testWidgets('unresolved state shows branded loading', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text('Balnadu'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('signed out opens welcome', (tester) async {
    backend.resolve();
    await tester.pumpWidget(app());
    expect(find.text('Begin the journey'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Local child startup'), findsNothing);
  });

  testWidgets('Firebase account enters existing startup', (tester) async {
    backend.initialAccount = const ParentAccount(name: 'Parent');
    backend.resolve();
    await tester.pumpWidget(app());
    expect(find.text('Local child startup'), findsOneWidget);
  });

  testWidgets('guest enters existing startup and persists choice', (
    tester,
  ) async {
    backend.resolve();
    await tester.pumpWidget(app());
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    expect(find.text('Local child startup'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AuthService.guestPreferenceKey), isTrue);
  });

  test('guest choice restores on next launch', () async {
    await auth.continueAsGuest();
    final nextBackend = FakeAuthBackend();
    final next = await AuthService(backend: nextBackend).init();
    nextBackend.resolve();
    expect(next.canEnter, isTrue);
    next.onClose();
    await nextBackend.changes.close();
  });

  test('successful Google sign in clears guest choice', () async {
    await auth.continueAsGuest();
    await auth.signInWithGoogle();
    expect(auth.account.value?.email, 'parent@example.com');
    expect(auth.guest.value, isFalse);
    expect(
      (await SharedPreferences.getInstance()).getBool(
        AuthService.guestPreferenceKey,
      ),
      isFalse,
    );
  });

  testWidgets('cancellation has no error', (tester) async {
    backend.resolve();
    backend.failure = const GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
    );
    await tester.pumpWidget(app());
    await openReturningParent(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(auth.error.value, isNull);
    expect(auth.account.value, isNull);
  });

  testWidgets('network failure displays friendly message', (tester) async {
    backend.resolve();
    backend.failure = FirebaseAuthException(code: 'network-request-failed');
    await tester.pumpWidget(app());
    await openReturningParent(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text(AuthService.networkMessage), findsOneWidget);
  });

  test('failed Google sign in preserves guest state and child data', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_child_profiles_v1', 'profile registry');
    await prefs.setString(
      'profile_profile_1_progress_results',
      'reading progress',
    );
    await prefs.setString('parent_pin', '1234');
    await auth.continueAsGuest();
    backend.failure = FirebaseAuthException(code: 'configuration-not-found');

    await auth.signInWithGoogle();

    expect(auth.guest.value, isTrue);
    expect(auth.account.value, isNull);
    expect(prefs.getString('local_child_profiles_v1'), 'profile registry');
    expect(
      prefs.getString('profile_profile_1_progress_results'),
      'reading progress',
    );
    expect(prefs.getString('parent_pin'), '1234');
  });

  testWidgets('repeated Google taps launch only once', (tester) async {
    backend.resolve();
    backend.signInPending = Completer<void>();
    await tester.pumpWidget(app());
    await openReturningParent(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pump();
    await tester.tap(find.text('Continue with Google'));
    await auth.signInWithGoogle();
    expect(backend.signInCalls, 1);
    backend.signInPending!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'sign out returns to welcome and retains all unrelated preferences',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('local_child_profiles_v1', 'profile registry');
      await prefs.setString(
        'profile_profile_1_progress_results',
        'reading progress',
      );
      await prefs.setString('parent_pin', '1234');
      await prefs.setString('settings_locale_code', 'kn');
      final before = {for (final key in prefs.getKeys()) key: prefs.get(key)};
      backend.initialAccount = const ParentAccount(name: 'Parent');
      backend.resolve();
      await tester.pumpWidget(app());
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Begin the journey'), findsOneWidget);
      expect(backend.signOutCalls, 1);
      expect(auth.guest.value, isFalse);
      for (final entry in before.entries) {
        expect(prefs.get(entry.key), entry.value);
      }
      // No child services are registered: auth cannot call reset/delete methods.
    },
  );

  testWidgets('guest account offers Google sign in', (tester) async {
    await auth.continueAsGuest();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AccountSection(auth: auth)),
      ),
    );
    expect(find.text('Guest mode'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
  });

  testWidgets('sign out removes pushed settings routes', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    backend.initialAccount = const ParentAccount(name: 'Parent');
    backend.resolve();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        builder: (context, child) => AuthGate(auth: auth, child: child!),
        home: const Scaffold(body: Text('Home startup')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: AccountSection(auth: auth)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Begin the journey'), findsOneWidget);
    expect(find.text('Account'), findsNothing);
    await auth.continueAsGuest();
    await tester.pumpAndSettle();
    expect(find.text('Home startup'), findsOneWidget);
    expect(find.text('Account'), findsNothing);
  });

  testWidgets('guest sign in preserves the current route', (tester) async {
    await auth.continueAsGuest();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        builder: (context, child) => AuthGate(auth: auth, child: child!),
        home: const Scaffold(body: Text('Home startup')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(body: AccountSection(auth: auth)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('parent@example.com'), findsOneWidget);
    expect(find.text('Home startup'), findsNothing);
  });

  testWidgets('all eight themes render in both appearances', (tester) async {
    backend.resolve();
    final originalPalette = AppColors.palette;
    addTearDown(() => AppColors.palette = originalPalette);
    for (final theme in AppColorTheme.values) {
      for (final dark in [false, true]) {
        AppColors.palette = theme.palette(dark);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forLocale(null, AppColors.palette),
            home: AuthGate(auth: auth, child: const SizedBox()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('signed in account shows name email and sign out', (
    tester,
  ) async {
    backend.initialAccount = const ParentAccount(
      name: 'Guardian',
      email: 'guardian@example.com',
    );
    backend.resolve();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AccountSection(auth: auth)),
      ),
    );
    expect(find.text('Guardian'), findsOneWidget);
    expect(find.text('guardian@example.com'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.byIcon(Icons.account_circle_outlined), findsOneWidget);
  });

  test('configuration and unknown failures are friendly', () {
    expect(
      AuthService.friendlyError(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      ),
      AuthService.configurationMessage,
    );
    expect(
      AuthService.friendlyError(StateError('private details')),
      AuthService.genericMessage,
    );
  });

  testWidgets('startup failure still allows offline guest', (tester) async {
    auth.onClose();
    backend.failInitialization = true;
    auth = await AuthService(backend: backend).init();
    await tester.pumpWidget(app());
    expect(find.text(AuthService.configurationMessage), findsOneWidget);
    await auth.continueAsGuest();
    await tester.pumpAndSettle();
    expect(find.text('Local child startup'), findsOneWidget);
  });

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    testWidgets('welcome fits width $width and enlarged text', (tester) async {
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      backend.resolve();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: AuthGate(auth: auth, child: const SizedBox()),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
