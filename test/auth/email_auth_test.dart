import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'fake_auth_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AuthService auth;
  late FakeAuthBackend backend;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
    backend.resolve();
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
  });
  Widget app({bool reducedMotion = false}) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
      child: child!,
    ),
    home: AuthGate(
      auth: auth,
      child: const Scaffold(body: Text('Existing app')),
    ),
  );
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(TextFormField),
  );
  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.ensureVisible(field(key));
    await tester.enterText(field(key), text);
    await tester.pump();
  }

  Future<void> fill(WidgetTester tester, {bool create = true}) async {
    if (create) await enter(tester, 'auth_name', ' Guardian ');
    await enter(tester, 'auth_email', ' Parent@Example.COM ');
    await enter(tester, 'auth_password', ' password with spaces ');
    if (create) {
      await enter(tester, 'auth_confirmation', ' password with spaces ');
    }
  }

  test(
    'registration normalizes name/email, preserves password, exposes Firebase UID',
    () async {
      await auth.continueAsGuest();
      expect(
        await auth.createAccountWithEmailPassword(
          name: ' Guardian ',
          email: ' Parent@Example.COM ',
          password: ' password ',
        ),
        isTrue,
      );
      expect(backend.createCalls, 1);
      expect(backend.submittedName, 'Guardian');
      expect(backend.submittedEmail, 'parent@example.com');
      expect(backend.submittedPassword, ' password ');
      expect(auth.account.value!.uid, 'email-parent-uid');
      expect(auth.account.value!.name, 'Guardian');
      expect(auth.canEnter, isTrue);
      expect(auth.guest.value, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {AuthService.guestPreferenceKey});
      expect(prefs.getBool(AuthService.guestPreferenceKey), isFalse);
    },
  );

  test(
    'email login shares existing auth state and preserves credentials exactly',
    () async {
      expect(
        await auth.signInWithEmailPassword(
          email: ' PARENT@example.com ',
          password: ' 12345678 ',
        ),
        isTrue,
      );
      expect(backend.emailLoginCalls, 1);
      expect(backend.submittedEmail, 'parent@example.com');
      expect(backend.submittedPassword, ' 12345678 ');
      expect(auth.account.value!.uid, 'email-parent-uid');
    },
  );

  test(
    'reset request trims email without changing its address or guest state',
    () async {
      await auth.continueAsGuest();
      expect(await auth.sendPasswordResetEmail(' Parent@Example.com '), isTrue);
      expect(backend.resetCalls, 1);
      expect(backend.submittedEmail, 'Parent@Example.com');
      expect(auth.account.value, isNull);
      expect(auth.guest.value, isTrue);
    },
  );

  test(
    'duplicate email submissions and other providers are blocked while pending',
    () async {
      backend.emailPending = Completer<void>();
      final pending = auth.signInWithEmailPassword(
        email: 'parent@example.com',
        password: '12345678',
      );
      await auth.signInWithEmailPassword(
        email: 'parent@example.com',
        password: '12345678',
      );
      await auth.createAccountWithEmailPassword(
        name: 'Guardian',
        email: 'parent@example.com',
        password: '12345678',
      );
      await auth.signInWithGoogle();
      await auth.continueAsGuest();
      await auth.sendPasswordResetEmail('parent@example.com');
      expect(backend.emailLoginCalls, 1);
      expect(backend.createCalls, 0);
      expect(backend.signInCalls, 0);
      expect(backend.resetCalls, 0);
      backend.emailPending!.complete();
      await pending;
      expect(auth.busy.value, isFalse);
    },
  );

  test(
    'service rejects malformed direct requests before calling backend',
    () async {
      await auth.createAccountWithEmailPassword(
        name: ' ',
        email: 'parent@example.com',
        password: '12345678',
      );
      await auth.createAccountWithEmailPassword(
        name: 'Guardian',
        email: 'broken',
        password: '12345678',
      );
      await auth.createAccountWithEmailPassword(
        name: 'Guardian',
        email: 'parent@example.com',
        password: 'short',
      );
      await auth.signInWithEmailPassword(email: 'broken', password: '12345678');
      await auth.sendPasswordResetEmail('broken');
      expect(backend.createCalls, 0);
      expect(backend.emailLoginCalls, 0);
      expect(backend.resetCalls, 0);
    },
  );

  const errors = {
    'email-already-in-use': 'An account already exists with this email.',
    'invalid-email': 'Enter a valid email address.',
    'weak-password': 'Choose a stronger password.',
    'user-not-found':
        'The email or password is incorrect. Please check and try again.',
    'wrong-password':
        'The email or password is incorrect. Please check and try again.',
    'invalid-credential':
        'The email or password is incorrect. Please check and try again.',
    'too-many-requests': 'Too many attempts. Please try again later.',
    'network-request-failed':
        "You're offline. Check your connection and try again.",
    'account-exists-with-different-credential':
        'This email already has an account. Try signing in with Google.',
    'credential-already-in-use':
        'This email already has an account. Try signing in with Google.',
  };
  for (final entry in errors.entries) {
    test(
      '${entry.key} maps to friendly text without raw backend details',
      () async {
        backend.failure = FirebaseAuthException(
          code: entry.key,
          message: 'private internal Firebase details',
        );
        expect(
          await auth.signInWithEmailPassword(
            email: 'parent@example.com',
            password: '12345678',
          ),
          isFalse,
        );
        expect(auth.error.value, entry.value);
        expect(auth.error.value, isNot(contains('private internal')));
        expect(auth.busy.value, isFalse);
      },
    );
  }

  testWidgets('account pages link to one another and dispose old forms', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tap(tester, 'Begin the journey');
    expect(find.text('Create your account'), findsOneWidget);
    await tap(tester, 'Log in');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tap(tester, 'Create account');
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
  });

  testWidgets(
    'empty registration fields reject submission with readable messages',
    (tester) async {
      await tester.pumpWidget(app());
      await tap(tester, 'Begin the journey');
      await tap(tester, 'Create account');
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(find.text('Passwords must match.'), findsOneWidget);
      expect(backend.createCalls, 0);
    },
  );

  for (final invalid in ['email', 'short', 'mismatch']) {
    testWidgets('registration rejects $invalid without a Firebase request', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tap(tester, 'Begin the journey');
      await fill(tester);
      await enter(
        tester,
        invalid == 'email'
            ? 'auth_email'
            : invalid == 'short'
            ? 'auth_password'
            : 'auth_confirmation',
        invalid == 'email'
            ? 'broken'
            : invalid == 'short'
            ? 'short'
            : 'different',
      );
      await tap(tester, 'Create account');
      expect(backend.createCalls, 0);
      expect(
        find.text(
          invalid == 'email'
              ? 'Enter a valid email address.'
              : invalid == 'short'
              ? 'Use at least 8 characters.'
              : 'Passwords must match.',
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('password toggles expose show/hide semantics independently', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tap(tester, 'Begin the journey');
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: field('auth_password'),
              matching: find.byType(TextField),
            ),
          )
          .obscureText,
      isFalse,
    );
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: field('auth_confirmation'),
              matching: find.byType(TextField),
            ),
          )
          .obscureText,
      isTrue,
    );
    expect(find.byTooltip('Hide password'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Show confirm password'));
    await tester.tap(find.byTooltip('Show confirm password'));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: field('auth_confirmation'),
              matching: find.byType(TextField),
            ),
          )
          .obscureText,
      isFalse,
    );
  });

  testWidgets(
    'registration invokes backend once and existing AuthGate opens app',
    (tester) async {
      await tester.pumpWidget(app());
      await tap(tester, 'Begin the journey');
      await fill(tester);
      await tap(tester, 'Create account');
      expect(backend.createCalls, 1);
      expect(find.text('Existing app'), findsOneWidget);
      expect(auth.account.value!.uid, 'email-parent-uid');
    },
  );

  testWidgets('login Done action invokes backend and opens existing app', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tap(tester, 'I already have an account');
    await fill(tester, create: false);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(backend.emailLoginCalls, 1);
    expect(find.text('Existing app'), findsOneWidget);
  });

  testWidgets('busy email CTA keeps size and blocks repeated taps', (
    tester,
  ) async {
    backend.emailPending = Completer<void>();
    await tester.pumpWidget(app());
    await tap(tester, 'I already have an account');
    await fill(tester, create: false);
    final button = find.ancestor(
      of: find.text('Log in'),
      matching: find.byType(OutlinedButton),
    );
    await tester.ensureVisible(button);
    final size = tester.getSize(button);
    await tester.tap(button);
    await tester.pump();
    expect(tester.getSize(button), size);
    await tester.tap(button);
    expect(backend.emailLoginCalls, 1);
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    backend.emailPending!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets(
    'friendly Firebase errors stay inline and preserve entered email',
    (tester) async {
      backend.failure = FirebaseAuthException(
        code: 'invalid-credential',
        message: 'private backend details',
      );
      await tester.pumpWidget(app());
      await tap(tester, 'I already have an account');
      await fill(tester, create: false);
      await tap(tester, 'Log in');
      expect(
        find.text(
          'The email or password is incorrect. Please check and try again.',
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(field('auth_email')).controller!.text,
        ' Parent@Example.COM ',
      );
      expect(find.textContaining('private backend'), findsNothing);
    },
  );

  testWidgets(
    'forgot password validates, requests once and confirms without routing',
    (tester) async {
      await tester.pumpWidget(app());
      await tap(tester, 'I already have an account');
      await tap(tester, 'Forgot password?');
      expect(find.text('Reset password'), findsOneWidget);
      await tap(tester, 'Send reset link');
      expect(backend.resetCalls, 0);
      await enter(tester, 'reset_email', ' Parent@Example.COM ');
      await tap(tester, 'Send reset link');
      expect(backend.resetCalls, 1);
      expect(find.text('Reset link sent'), findsOneWidget);
      await tap(tester, 'OK');
      expect(find.text('Welcome back'), findsOneWidget);
      expect(auth.account.value, isNull);
    },
  );

  testWidgets('reduced motion has no translation transition', (tester) async {
    await tester.pumpWidget(app(reducedMotion: true));
    await tap(tester, 'Begin the journey');
    expect(
      find.descendant(
        of: find.byType(AnimatedSwitcher),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, Duration.zero);
  });

  for (final size in [
    const Size(320, 568),
    const Size(360, 800),
    const Size(393, 852),
    const Size(412, 915),
    const Size(852, 393),
  ]) {
    testWidgets('forms and keyboard remain reachable at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app());
      for (final action in ['Begin the journey', 'I already have an account']) {
        await tap(tester, action);
        expect(
          tester.getTopLeft(find.byKey(const ValueKey('auth_back'))).dy,
          greaterThanOrEqualTo(0),
        );
        await tester.ensureVisible(field('auth_password'));
        await tester.tap(field('auth_password'));
        tester.view.viewInsets = const FakeViewPadding(bottom: 240);
        await tester.pumpAndSettle();
        await tester.ensureVisible(field('auth_password'));
        expect(
          tester.getBottomLeft(field('auth_password')).dy,
          lessThanOrEqualTo(size.height - 240),
        );
        await tester.ensureVisible(find.text('Continue with Google'));
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
        await tester.tap(find.byKey(const ValueKey('auth_back')));
        await tester.pumpAndSettle();
      }
      addTearDown(tester.view.resetViewInsets);
    });
  }
}
