import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';
import 'package:jain_stories_app/widgets/auth/auth_components.dart';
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
    Get.reset();
  });
  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.text(authText(key)));
    await tester.tap(find.text(authText(key)));
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 740),
    const Size(390, 844),
    const Size(412, 915),
    const Size(430, 932),
    const Size(600, 960),
    const Size(800, 600),
    const Size(1024, 768),
  ]) {
    for (final language in ['en', 'hi', 'kn']) {
      for (final dark in [false, true]) {
        testWidgets(
          'gateway $size $language dark=$dark at enlarged text with keyboard',
          (tester) async {
            Get.locale = Locale(language);
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetViewInsets);
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(
                  brightness: dark ? Brightness.dark : Brightness.light,
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(1.6),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: AuthScreen(auth: auth),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(AuthStoryWindow), findsOneWidget);
            await tap(tester, 'auth_begin');
            expect(find.byType(TextFormField), findsNWidgets(4));
            // Google is first in the form, ahead of name and email.
            expect(
              tester.getTopLeft(find.text(authText('auth_google_continue'))).dy,
              lessThan(
                tester.getTopLeft(find.byKey(const ValueKey('auth_name'))).dy,
              ),
            );
            final confirmation = find.byKey(
              const ValueKey('auth_confirmation'),
            );
            await tester.ensureVisible(confirmation);
            // This check simulates the keyboard over the form, independent of
            // where the field's center lies in a clipped viewport.
            await tester.showKeyboard(confirmation);
            tester.view.viewInsets = const FakeViewPadding(bottom: 260);
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.text(authText('auth_create')));
            expect(tester.takeException(), isNull);
            tester.view.resetViewInsets();
            FocusManager.instance.primaryFocus?.unfocus();
            await tester.pumpAndSettle();
            await tap(tester, 'auth_login');
            expect(find.byType(TextFormField), findsNWidgets(2));
            await tap(tester, 'auth_forgot');
            tester.view.viewInsets = const FakeViewPadding(bottom: 260);
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.text(authText('auth_reset_send')));
            expect(tester.takeException(), isNull);
            await tap(tester, 'auth_cancel');
            expect(backend.signInCalls, 0);
          },
        );
      }
    }
  }

  testWidgets('returning to Welcome does not replay its introduction', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AuthScreen(auth: auth)));
    await tester.pumpAndSettle();
    await tap(tester, 'auth_begin');
    await tester.tap(find.byKey(const ValueKey('auth_back')));
    await tester.pumpAndSettle();
    for (final entry in tester.widgetList<AuthEntrance>(
      find.byType(AuthEntrance),
    )) {
      expect(entry.animation.value, 1);
      expect(entry.animation.status, AnimationStatus.completed);
    }
  });

  testWidgets(
    'Google loading blocks email and navigation then restores controls',
    (tester) async {
      backend.signInPending = Completer<void>();
      await tester.pumpWidget(MaterialApp(home: AuthScreen(auth: auth)));
      await tester.pumpAndSettle();
      await tap(tester, 'auth_have_account');
      await tester.tap(find.text(authText('auth_google_continue')));
      await tester.pump();
      expect(backend.signInCalls, 1);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('auth_back')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<AuthPrimaryButton>(
              find.byWidgetPredicate((w) => w is AuthPrimaryButton && w.google),
            )
            .loading,
        isTrue,
      );
      backend.signInPending!.complete();
      await tester.pumpAndSettle();
      expect(auth.busy.value, isFalse);
      expect(auth.account.value?.email, 'parent@example.com');
    },
  );
}
