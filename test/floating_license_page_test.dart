import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/licenses_page.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;

class _Entry extends LicenseEntry {
  const _Entry(this.packages, this.paragraphs);

  @override
  final List<String> packages;
  @override
  final List<LicenseParagraph> paragraphs;
}

Widget _app() => GetMaterialApp(
  theme: AppTheme.forLocale(const Locale('en', 'US'), AppPalette.light),
  home: Builder(
    builder: (context) => Scaffold(
      body: TextButton(
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const BalnaduLicensesPage()),
        ),
        child: const Text('Open licenses'),
      ),
    ),
  ),
);

void main() {
  setUp(loadFonts);
  tearDown(() {
    LicenseRegistry.reset();
    Get.reset();
  });

  testWidgets('long package names ellipsize with complete heading semantics', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    try {
      const package =
          'balnadu_review_registry_with_a_long_localized_plugin_identifier';
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(
        () => Stream.value(
          const _Entry(
            [package],
            [LicenseParagraph('Attribution remains complete.', 0)],
          ),
        ),
      );
      await tester.pumpWidget(_app());
      await tester.tap(find.text('Open licenses'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('license_package_$package')));
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('license_detail_header_title'));
      final text = tester.widget<Text>(title);
      final bounds = tester.getRect(title);
      final back = tester.getRect(
        find.byKey(const ValueKey('license_detail_back_button')),
      );
      expect(text.data, package);
      expect(text.maxLines, 1);
      expect(
        tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
        isTrue,
      );
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.getSemantics(title).label, contains(package));
      expect(back.size, const Size(48, 48));
      expect((bounds.center.dx - 160).abs(), lessThan(1));
      expect(bounds.top, greaterThan(back.bottom));
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position;
      scroll.jumpTo(104);
      await tester.pump();
      expect(tester.getRect(title).left, greaterThan(back.right));
      scroll.jumpTo(0);
      await tester.pump();
      expect(tester.getRect(title), bounds);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'all registry bindings and text survive floating list/detail routes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(
        () => Stream.fromIterable([
          const _Entry(
            ['application'],
            [LicenseParagraph('App attribution', 0)],
          ),
          _Entry(
            ['Zulu', 'alpha'],
            [
              const LicenseParagraph(
                'Centered copyright',
                LicenseParagraph.centeredIndent,
              ),
              const LicenseParagraph('Indented permission', 2),
              for (var i = 0; i < 35; i++)
                LicenseParagraph(
                  'Complete permission paragraph $i. Redistribution terms remain available.',
                  0,
                ),
            ],
          ),
          const _Entry(
            ['alpha'],
            [LicenseParagraph('Second license final attribution', 0)],
          ),
        ]),
      );
      await tester.pumpWidget(_app());
      await tester.tap(find.text('Open licenses'));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
      expect(
        find.byKey(const ValueKey('license_package_application')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('license_package_alpha')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('license_package_Zulu')),
        findsOneWidget,
      );
      expect(find.text('2 licenses.'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('application')).dy,
        lessThan(tester.getTopLeft(find.text('alpha')).dy),
      );
      expect(
        tester.getTopLeft(find.text('alpha')).dy,
        lessThan(tester.getTopLeft(find.text('Zulu')).dy),
      );
      await tester.tap(find.byKey(const ValueKey('license_package_alpha')));
      await tester.pumpAndSettle();
      final title = find.byKey(const ValueKey('license_detail_header_title'));
      final back = find.byKey(const ValueKey('license_detail_back_button'));
      final initialTitle = tester.getRect(title);
      final initialBack = tester.getRect(back);
      final centered = tester.widget<Text>(find.text('Centered copyright'));
      expect(centered.textAlign, TextAlign.center);
      expect(centered.style?.fontWeight, FontWeight.bold);
      expect(tester.getTopLeft(find.text('Indented permission')).dx, 56);
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).last)
          .position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getRect(title), isNot(initialTitle));
      expect(tester.getRect(title).left, greaterThan(initialBack.right));
      expect(tester.getRect(back), initialBack);
      expect(find.text('Second license final attribution'), findsOneWidget);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(tester.getRect(title), initialTitle);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('licenses_header_title')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('licenses_back_button')));
      await tester.pumpAndSettle();
      expect(find.text('Open licenses'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('license registry errors expose a working retry', (tester) async {
    LicenseRegistry.reset();
    var fail = true;
    LicenseRegistry.addLicense(
      () => fail
          ? Stream<LicenseEntry>.error(StateError('registry unavailable'))
          : Stream.value(
              const _Entry(
                ['recovered'],
                [LicenseParagraph('Recovered text', 0)],
              ),
            ),
    );
    await tester.pumpWidget(_app());
    await tester.tap(find.text('Open licenses'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump();
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    fail = false;
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('license_package_recovered')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
