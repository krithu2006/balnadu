import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import 'fake_auth_backend.dart';

void main() {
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

  Widget app({bool reducedMotion = false, double scale = 1}) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reducedMotion,
        textScaler: TextScaler.linear(scale),
      ),
      child: child!,
    ),
    home: AuthGate(
      auth: auth,
      child: const Scaffold(body: Text('Existing child startup')),
    ),
  );

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('first launch shows Welcome and no auth forms', (tester) async {
    await tester.pumpWidget(app());
    expect(
      find.text('A world of Jain stories, made for young minds.'),
      findsOneWidget,
    );
    expect(find.text('Begin the journey'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(backend.signInCalls, 0);
  });

  for (final entry in ['Begin the journey', 'I already have an account']) {
    final firstTime = entry == 'Begin the journey';
    testWidgets('$entry opens distinct page and back returns to Welcome', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tap(tester, entry);
      expect(
        find.text(firstTime ? 'Create your account' : 'Welcome back'),
        findsOneWidget,
      );
      expect(find.text('Begin the journey'), findsNothing);
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(backend.signInCalls, 0);
      expect(find.byType(TextField), findsNWidgets(firstTime ? 4 : 2));
      await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
      await tester.tap(find.byKey(const ValueKey('auth_back')));
      await tester.pumpAndSettle();
      expect(find.text('Begin the journey'), findsOneWidget);
    });

    testWidgets(
      '$entry Google uses the existing backend once and keeps button size',
      (tester) async {
        backend.signInPending = Completer<void>();
        await tester.pumpWidget(app());
        await tap(tester, entry);
        final button = find.ancestor(
          of: find.text('Continue with Google'),
          matching: find.byType(OutlinedButton),
        );
        await tester.ensureVisible(button);
        final size = tester.getSize(button);
        await tester.tap(button);
        await tester.pump();
        expect(tester.getSize(button), size);
        await tester.tap(button);
        expect(backend.signInCalls, 1);
        expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
        backend.signInPending!.complete();
        await tester.pumpAndSettle();
        expect(find.text('Existing child startup'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'floating Back remains disabled while Google sign-in is pending',
    (tester) async {
      backend.signInPending = Completer<void>();
      await tester.pumpWidget(app());
      await tap(tester, 'I already have an account');
      final back = find.byKey(const ValueKey('auth_back'));
      final headerBounds = tester.getRect(
        find.byKey(const ValueKey('auth_fixed_header')),
      );
      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pump();
      expect(tester.widget<IconButton>(back).onPressed, isNull);
      await tester.tap(back);
      await tester.pump();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(backend.signInCalls, 1);
      expect(
        tester.getRect(find.byKey(const ValueKey('auth_fixed_header'))),
        headerBounds,
      );
      backend.signInPending!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Existing child startup'), findsOneWidget);
    },
  );

  for (final entry in [
    null,
    'Begin the journey',
    'I already have an account',
  ]) {
    testWidgets(
      'guest from ${entry ?? 'Welcome'} uses existing persisted choice',
      (tester) async {
        await tester.pumpWidget(app());
        if (entry != null) await tap(tester, entry);
        await tap(tester, 'Continue as guest');
        expect(find.text('Existing child startup'), findsOneWidget);
        expect(
          (await SharedPreferences.getInstance()).getBool(
            AuthService.guestPreferenceKey,
          ),
          isTrue,
        );
        expect(backend.signInCalls, 0);
      },
    );
  }

  testWidgets('reduced motion switches instantly', (tester) async {
    await tester.pumpWidget(app(reducedMotion: true));
    await tester.ensureVisible(find.text('Begin the journey'));
    await tester.tap(find.text('Begin the journey'));
    await tester.pump();
    expect(find.text('Create your account'), findsOneWidget);
    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, Duration.zero);
  });

  testWidgets('all three pages work across eight themes and both appearances', (
    tester,
  ) async {
    final original = AppColors.palette;
    addTearDown(() => AppColors.palette = original);
    for (final theme in AppColorTheme.values) {
      for (final dark in [false, true]) {
        AppColors.palette = theme.palette(dark);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forLocale(null, AppColors.palette),
            home: AuthScreen(auth: auth),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<GlassPageAtmosphere>(find.byType(GlassPageAtmosphere))
              .palette,
          same(AppColors.palette),
          reason: 'Auth must retain the selected theme ground before sign-in.',
        );
        for (final entry in [
          'Begin the journey',
          'I already have an account',
        ]) {
          await tap(tester, entry);
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
          await tester.tap(find.byKey(const ValueKey('auth_back')));
          await tester.pumpAndSettle();
        }
      }
    }
  });

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    testWidgets('three pages at $width with enlarged text on a short screen', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 520);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(scale: 1.5));
      for (final entry in ['Begin the journey', 'I already have an account']) {
        await tap(tester, entry);
        await tester.ensureVisible(find.text('Continue as guest'));
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
        await tester.tap(find.byKey(const ValueKey('auth_back')));
        await tester.pumpAndSettle();
      }
    });
  }
}
