import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/fixture_journey.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';

class _MissingStudyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) {
    if (key.endsWith('fixture-study-bench-v1.png')) {
      return Future.error(FlutterError('Study image unavailable'));
    }
    return rootBundle.load(key);
  }
}

void main() {
  testWidgets('study remains usable if the background image cannot load', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: _MissingStudyBundle(),
          child: BanyanFixtureJourney(
            profileId: 'child',
            isCurrent: () => true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(ValueKey('grove-station-$i')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grove-reveal')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grove-return')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('grove-practice')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grove-choice-fixture_a')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, skip: !banyanFixtureReview);

  testWidgets('departing station map cannot receive taps during transition', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: BanyanFixtureJourney(profileId: 'child', isCurrent: () => true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('grove-station-0')));
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      find.byKey(const ValueKey('grove-station-1')).hitTestable(),
      findsNothing,
    );
    expect(
      tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!
          .toStringDeep(),
      isNot(contains('Station B')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grove-reveal')).hitTestable(),
      findsOneWidget,
    );
    semantics.dispose();
  }, skip: !banyanFixtureReview);

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    for (final locale in [
      const Locale('en'),
      const Locale('kn'),
      const Locale('hi'),
    ]) {
      testWidgets('fixture route fits $size with $locale and large text', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(() => Get.locale = null);
        Get.locale = locale;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: BanyanFixtureJourney(
              profileId: 'child',
              isCurrent: () => true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final station = find.byKey(const ValueKey('grove-station-0'));
        await tester.ensureVisible(station);
        await tester.tap(station);
        await tester.pumpAndSettle();
        final reveal = find.byKey(const ValueKey('grove-reveal'));
        await tester.ensureVisible(reveal);
        await tester.tap(reveal);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('grove-return')));
        await tester.tap(find.byKey(const ValueKey('grove-return')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('grove-station-1')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('grove-reveal')));
        await tester.tap(find.byKey(const ValueKey('grove-reveal')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('grove-return')));
        await tester.tap(find.byKey(const ValueKey('grove-return')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('grove-practice')),
        );
        await tester.tap(find.byKey(const ValueKey('grove-practice')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('grove-choice-fixture_a')),
        );
        await tester.tap(find.byKey(const ValueKey('grove-choice-fixture_a')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }, skip: !banyanFixtureReview);
    }
  }
  testWidgets('fixture labels follow the selected app language', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    for (final (locale, title) in [
      (const Locale('hi'), 'बरगद उपवन · परीक्षण'),
      (const Locale('kn'), 'ಆಲದ ತೋಪು · ಪರೀಕ್ಷೆ'),
      (const Locale('en'), 'Banyan Grove · fixture review'),
    ]) {
      Get.locale = locale;
      await tester.pumpWidget(
        MaterialApp(
          home: BanyanFixtureJourney(profileId: 'child', isCurrent: () => true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
    Get.locale = null;
  }, skip: !banyanFixtureReview);

  testWidgets('review journey teaches all stations before assessment', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: BanyanFixtureJourney(profileId: 'child', isCurrent: () => true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Station A'), findsOneWidget);
    expect(find.byKey(const ValueKey('grove-assessment')), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(ValueKey('grove-station-$i')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grove-reveal')));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(['Star', 'Circle', 'Triangle', 'Square'][i]),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('grove-return')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('grove-assessment')), findsOneWidget);
    expect(find.byKey(const ValueKey('grove-match')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('grove-practice')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('grove-study-background')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Star'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('grove-choice-fixture_a')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grove-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('grove-next-question')));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('grove-prompt-picture')), findsOneWidget);
    expect(find.byKey(const ValueKey('grove-prompt-name')), findsNothing);
    expect(find.bySemanticsLabel('Star'), findsOneWidget);
    semantics.dispose();
  }, skip: !banyanFixtureReview);
}
