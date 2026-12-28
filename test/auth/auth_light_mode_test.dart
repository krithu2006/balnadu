import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/auth_components.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';
import 'package:jain_stories_app/widgets/optical_glass.dart';
import 'fake_auth_backend.dart';

void main() {
  late AuthService auth;
  late FakeAuthBackend backend;
  late AppThemeService theme;
  late AppPalette original;
  setUp(() async {
    original = AppColors.palette;
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync(() => ProfileService().init());
    theme = await Get.putAsync(() => AppThemeService().init());
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
    backend.resolve();
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
    Get.reset();
    AppColors.palette = original;
  });
  Widget app({double scale = 1, double keyboard = 0}) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        viewInsets: EdgeInsets.only(bottom: keyboard),
      ),
      child: child!,
    ),
    home: AuthScreen(auth: auth),
  );
  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
    await tester.tap(find.byKey(const ValueKey('auth_back')));
    await tester.pumpAndSettle();
  }

  void expectAppearance(WidgetTester tester, bool dark) {
    final context = tester.element(find.byType(AuthHeading).first);
    final colors = Theme.of(context).colorScheme;
    expect(colors.brightness, dark ? Brightness.dark : Brightness.light);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      theme.activePalette.background,
    );
    final overlay = tester
        .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .value;
    expect(
      overlay.statusBarIconBrightness,
      dark ? Brightness.light : Brightness.dark,
    );
    expect(
      overlay.systemNavigationBarIconBrightness,
      dark ? Brightness.light : Brightness.dark,
    );
    if (!dark) {
      double contrast(Color a, Color b) {
        final x = a.computeLuminance(), y = b.computeLuminance();
        return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
      }

      expect(
        contrast(colors.onSurface, theme.activePalette.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(colors.onSurfaceVariant, theme.activePalette.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(colors.onPrimary, colors.primary),
        greaterThanOrEqualTo(4.5),
      );
      // Welcome shows the unfiltered artwork; forms share one bounded pane.
      if (find.byType(AuthTextField).evaluate().isNotEmpty) {
        expect(
          find.descendant(
            of: find.byType(AuthGlassPane),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is BackdropFilter &&
                  w.filter ==
                      ImageFilter.blur(
                        sigmaX: Lens.menu.blur,
                        sigmaY: Lens.menu.blur,
                      ),
            ),
          ),
          findsOneWidget,
        );
      }
    }
    expect(tester.takeException(), isNull);
  }

  for (final dark in [false, true]) {
    for (final size in [
      const Size(320, 520),
      const Size(360, 740),
      const Size(390, 844),
      const Size(430, 932),
      const Size(800, 1024),
      const Size(844, 390),
    ]) {
      for (final scale in [1.0, 1.8]) {
        testWidgets(
          'three auth pages ${dark ? 'dark' : 'light'} $size text $scale',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
            await tester.pumpWidget(app(scale: scale));
            await tester.pumpAndSettle();
            expectAppearance(tester, false);
            for (final entry in [
              'Begin the journey',
              'I already have an account',
            ]) {
              await tap(tester, entry);
              expectAppearance(tester, false);
              await tester.ensureVisible(find.text('Continue with Google'));
              final button = find.ancestor(
                of: find.text('Continue with Google'),
                matching: find.byType(OutlinedButton),
              );
              expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
              await tester.ensureVisible(find.text('Continue as guest'));
              expect(tester.takeException(), isNull);
              await back(tester);
            }
            expect(backend.signInCalls, 0);
          },
        );
      }
    }
  }

  testWidgets(
    'mounted auth stays light through legacy settings and palette changes without losing input',
    (tester) async {
      theme.setMode(AppThemeMode.light);
      await tester.pumpWidget(app());
      await tap(tester, 'Begin the journey');
      await tester.enterText(find.byKey(const ValueKey('auth_name')), 'Parent');
      final state = tester.state(find.byType(AuthScreen));
      for (final dark in [true, false, true, false]) {
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        await tester.pumpAndSettle();
        expectAppearance(tester, false);
        expect(tester.state(find.byType(AuthScreen)), same(state));
        expect(find.text('Parent'), findsOneWidget);
        expect(find.text('Create your account'), findsOneWidget);
      }
      theme.setColorTheme(AppColorTheme.ocean);
      await tester.pumpAndSettle();
      expectAppearance(tester, false);
      theme.setMode(AppThemeMode.system);
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      for (final brightness in [Brightness.dark, Brightness.light]) {
        tester.binding.platformDispatcher.platformBrightnessTestValue =
            brightness;
        await tester.pumpAndSettle();
        expectAppearance(tester, false);
        expect(find.text('Parent'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'pre-service auth follows inherited theme without a child profile',
    (tester) async {
      await Get.delete<AppThemeService>(force: true);
      await Get.delete<ProfileService>(force: true);
      AppColors.palette = AppColorTheme.signature.palette(true);
      for (final dark in [false, true, false]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.forLocale(
              null,
              AppColorTheme.signature.palette(dark),
            ),
            home: AuthScreen(auth: auth),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(AuthHeading));
        expect(
          Theme.of(context).brightness,
          dark ? Brightness.dark : Brightness.light,
        );
        expect(
          tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          AppColorTheme.signature.palette(dark).background,
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final dark in [false, true]) {
    testWidgets('keyboard and focus remain usable ${dark ? 'dark' : 'light'}', (
      tester,
    ) async {
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(scale: 1.8, keyboard: 280));
      await tap(tester, 'Begin the journey');
      final field = find.byKey(const ValueKey('auth_password'));
      await tester.ensureVisible(field);
      await tester.tap(
        find.descendant(of: field, matching: find.byType(TextFormField)),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<EditableText>(
              find.descendant(of: field, matching: find.byType(EditableText)),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await tester.ensureVisible(find.text('Create account'));
      expect(tester.takeException(), isNull);
    });
    for (final entry in [
      null,
      'Begin the journey',
      'I already have an account',
    ]) {
      testWidgets(
        'guest handler ${entry ?? 'Welcome'} ${dark ? 'dark' : 'light'}',
        (tester) async {
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          await tester.pumpWidget(app());
          if (entry != null) await tap(tester, entry);
          final semantics = tester.ensureSemantics();
          final button = find.widgetWithText(TextButton, 'Continue as guest');
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(
            tester.getSemantics(button),
            matchesSemantics(
              label: 'Continue as guest',
              isButton: true,
              hasEnabledState: true,
              isEnabled: true,
              isFocusable: true,
              hasTapAction: true,
              hasFocusAction: true,
            ),
          );
          semantics.dispose();
          await tap(tester, 'Continue as guest');
          expect(auth.canEnter, isTrue);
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
    for (final entry in ['Begin the journey', 'I already have an account']) {
      testWidgets('Google handler $entry ${dark ? 'dark' : 'light'}', (
        tester,
      ) async {
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        await tester.pumpWidget(app());
        await tap(tester, entry);
        final icon = tester.widget<Image>(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName == 'assets/logo/google_g.png',
          ),
        );
        expect(icon.color, isNull);
        await tap(tester, 'Continue with Google');
        expect(backend.signInCalls, 1);
        expect(auth.canEnter, isTrue);
      });
    }
  }
}
