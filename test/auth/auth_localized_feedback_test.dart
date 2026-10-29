import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/data/auth_translations.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'fake_auth_backend.dart';

void main() {
  test('all auth translation keys exist in the existing EN HI KN tables', () {
    final tables = AppTranslations().keys;
    expect(authHindi.keys.toSet(), authEnglish.keys.toSet());
    expect(authKannada.keys.toSet(), authEnglish.keys.toSet());
    for (final locale in ['en_US', 'hi_IN', 'kn_IN']) {
      for (final key in authEnglish.keys) {
        expect(tables[locale]![key], isNotEmpty, reason: '$locale $key');
      }
    }
  });

  test('auth widgets use localization keys for labels and feedback', () {
    for (final path in [
      'lib/screens/auth/auth_screen.dart',
      'lib/widgets/auth/account_section.dart',
      'lib/widgets/auth/password_reset_dialog.dart',
      'lib/widgets/auth/change_password_dialog.dart',
      'lib/widgets/auth/password_dialog_components.dart',
      'lib/widgets/auth/auth_feedback_banner.dart',
    ]) {
      final code = File(path).readAsStringSync();
      for (final entry in authEnglish.entries) {
        if (entry.value == 'you@example.com') continue;
        expect(
          code.contains("'${entry.value}'") ||
              code.contains('"${entry.value}"'),
          isFalse,
          reason: '$path ${entry.key}',
        );
      }
    }
  });

  for (final locale in [
    const Locale('en', 'US'),
    const Locale('hi', 'IN'),
    const Locale('kn', 'IN'),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'localized auth errors and password flows $locale scale=$scale at 320dp',
        (tester) async {
          Get.testMode = true;
          SharedPreferences.setMockInitialValues({});
          final backend = FakeAuthBackend();
          final auth = (await tester.runAsync(
            () => AuthService(backend: backend).init(),
          ))!;
          backend.resolve();
          final original = AppColors.palette;
          AppColors.palette = AppColorTheme.signature.palette(true);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(320, 900);
          addTearDown(() async {
            auth.onClose();
            await backend.changes.close();
            Get.reset();
            Get.locale = null;
            AppColors.palette = original;
            tester.view.resetDevicePixelRatio();
            tester.view.resetPhysicalSize();
            tester.view.resetViewInsets();
          });
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: locale,
              fallbackLocale: const Locale('en', 'US'),
              theme: AppTheme.forLocale(locale, AppColors.palette),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: AuthGate(auth: auth, child: child!),
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: AccountSection(auth: auth),
                  ),
                ),
              ),
            ),
          );
          Future<void> tap(String key) async {
            final button = find.text(authText(key)).last;
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            await tester.tap(button);
            await tester.pumpAndSettle();
          }

          Finder field(String key) => find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(TextFormField),
          );
          Future<void> enter(String key, String value) async {
            await tester.ensureVisible(field(key));
            await tester.enterText(field(key), value);
            await tester.pump();
          }

          await tester.pumpAndSettle();
          await tap('auth_have_account');
          await enter('auth_email', 'broken');
          await enter('auth_password', '12345678');
          await tap('auth_login');
          expect(find.text(authText('auth_validate_email')), findsOneWidget);
          expect(backend.emailLoginCalls, 0);
          await enter('auth_email', 'Parent@Example.com');
          backend.failure = FirebaseAuthException(
            code: 'invalid-credential',
            message: 'secret SDK details',
          );
          await tap('auth_login');
          expect(
            find.text(authText('auth_signin_error_title')),
            findsOneWidget,
          );
          expect(
            find.text(authText('auth_signin_error_message')),
            findsOneWidget,
          );
          expect(find.textContaining('secret SDK'), findsNothing);
          await tap('auth_try_again');
          expect(
            tester.widget<TextFormField>(field('auth_email')).controller!.text,
            'Parent@Example.com',
          );
          await tap('auth_forgot');
          expect(
            tester.widget<TextFormField>(field('reset_email')).controller!.text,
            'Parent@Example.com',
          );
          backend.failure = FirebaseAuthException(
            code: 'network-request-failed',
          );
          await tap('auth_reset_send');
          expect(find.text(authText('auth_reset_error_title')), findsOneWidget);
          await tap('auth_try_again');
          backend.failure = null;
          backend.emailPending = Completer<void>();
          await tester.ensureVisible(find.text(authText('auth_reset_send')));
          await tester.tap(find.text(authText('auth_reset_send')));
          await tester.pump();
          expect(find.text(authText('auth_reset_success_title')), findsNothing);
          expect(backend.resetCalls, 2);
          backend.emailPending!.complete();
          await tester.pumpAndSettle();
          expect(
            find.text(authText('auth_reset_success_message')),
            findsOneWidget,
          );
          await tap('auth_ok');
          backend.emailPending = null;
          backend.changes.add(
            const ParentAccount(
              uid: 'A',
              name: 'Parent',
              email: 'p@example.com',
              providerIds: ['password'],
            ),
          );
          await tester.pumpAndSettle();
          await tap('auth_change_title');
          await tap('auth_change_save');
          expect(find.text(authText('auth_validate_current')), findsOneWidget);
          await enter('change_current', '12345678');
          await enter('change_new', '123456789');
          await enter('change_confirm', 'different');
          await tap('auth_change_save');
          expect(find.text(authText('auth_validate_match')), findsOneWidget);
          await enter('change_confirm', '123456789');
          expect(
            find.byTooltip(
              authText('auth_show_password', {
                'field': authText('auth_current_password').toLowerCase(),
              }),
            ),
            findsOneWidget,
          );
          await tap('auth_change_save');
          expect(
            find.text(authText('auth_change_success_title')),
            findsOneWidget,
          );
          await tap('auth_done');
          await tester.runAsync(
            () => auth.handleInvalidLogin(
              FirebaseAuthException(code: 'user-token-expired'),
              'A',
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(authText('auth_signin_again_title')),
            findsOneWidget,
          );
          expect(
            find.text(authText('auth_signin_again_message')),
            findsOneWidget,
          );
          await tap('auth_signin');
          expect(find.byKey(const ValueKey('auth_email')), findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(find.byType(SnackBar), findsNothing);
        },
      );
    }
  }
}
