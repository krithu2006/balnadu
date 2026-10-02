import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'fake_auth_backend.dart';

void main() {
  late AuthService auth;
  late FakeAuthBackend backend;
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

  // Matches main.dart: the gate surrounds the app Navigator in builder.
  // Putting the gate in home would supply an Overlay and hide this regression.
  Widget app() => GetMaterialApp(
    home: const Scaffold(body: Text('Existing app')),
    builder: (context, child) => AuthGate(auth: auth, child: child!),
  );
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('builder-mounted auth supports both forms and back', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    for (final entry in ['Begin the journey', 'I already have an account']) {
      await tap(tester, entry);
      expect(
        find.byType(TextFormField),
        findsNWidgets(entry == 'Begin the journey' ? 4 : 2),
      );
      await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
      await tester.tap(find.byKey(const ValueKey('auth_back')));
      await tester.pumpAndSettle();
      expect(find.text('Begin the journey'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('builder forms switch and expose accessible password toggles', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app());
    await tap(tester, 'Begin the journey');
    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.byTooltip('Hide password'))
          .getSemanticsData()
          .tooltip,
      contains('Hide password'),
    );
    final password = find.descendant(
      of: find.byKey(const ValueKey('auth_password')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    await tester.ensureVisible(find.byTooltip('Show confirm password'));
    await tester.tap(find.byTooltip('Show confirm password'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.byTooltip('Hide confirm password'))
          .getSemanticsData()
          .tooltip,
      contains('Hide confirm password'),
    );
    await tap(tester, 'Log in');
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    await tap(tester, 'Create account');
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('builder login supports keyboard, selection and reset dialog', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tap(tester, 'I already have an account');
    final email = find.descendant(
      of: find.byKey(const ValueKey('auth_email')),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(email);
    await tester.enterText(email, 'parent@example.com');
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.longPress(email);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'Forgot password?');
    expect(find.byType(Dialog), findsOneWidget);
    await tap(tester, 'Send reset link');
    expect(backend.resetCalls, 1);
    expect(find.text('Reset link sent'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  for (final entry in ['Begin the journey', 'I already have an account']) {
    testWidgets('$entry Google keeps existing service in builder root', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tap(tester, entry);
      await tap(tester, 'Continue with Google');
      expect(backend.signInCalls, 1);
      expect(find.text('Existing app'), findsOneWidget);
    });
  }

  testWidgets(
    'builder guest enters original app and Settings Google still works',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(body: AccountSection(auth: auth)),
          builder: (context, child) => AuthGate(auth: auth, child: child!),
        ),
      );
      await tap(tester, 'Continue as guest');
      expect(auth.guest.value, isTrue);
      await tap(tester, 'Sign in with Google');
      expect(backend.signInCalls, 1);
      expect(auth.guest.value, isFalse);
    },
  );

  testWidgets('builder forms fit 320dp without layout or Overlay exceptions', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(app());
    await tap(tester, 'Begin the journey');
    await tap(tester, 'Log in');
    await tap(tester, 'Create account');
    expect(tester.takeException(), isNull);
  });
}
