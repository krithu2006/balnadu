import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/profile_glass_dialog.dart';

const _panelKey = ValueKey('profile-glass-dialog');

Widget _host({
  required WidgetBuilder contents,
  bool reducedMotion = false,
  bool barrierDismissible = true,
  double Function()? keyboardInset,
  ThemeData? theme,
}) => MaterialApp(
  theme: theme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reducedMotion,
      viewInsets: EdgeInsets.only(bottom: keyboardInset?.call() ?? 0),
    ),
    child: child!,
  ),
  home: Scaffold(
    body: ColoredBox(
      color: const Color(0xFFDB724E),
      child: Center(
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => showProfileGlassDialog<void>(
              context: context,
              builder: contents,
              barrierDismissible: barrierDismissible,
            ),
            child: const Text('Open profile dialog'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('compact Profile popup is centered with real bounded glass', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host(
        contents: (context) =>
            const SizedBox(height: 160, child: Text('Badge details')),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();

    final panel = tester.getRect(find.byKey(_panelKey));
    expect(panel.left, closeTo(22, 1));
    expect(panel.right, closeTo(368, 1));
    expect(panel.center.dy, closeTo(422, 1));
    expect(panel.height, closeTo(160, 1));
    final glass = tester.widget<GlassSurface>(find.byKey(_panelKey));
    expect(glass.blurSigma, 14);
    expect(glass.fill!.a, closeTo(.28, .01));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-glass-dialog-scroll')),
      findsOneWidget,
    );

    await tester.tapAt(const Offset(4, 4));
    await tester.pump();
    expect(find.byKey(_panelKey), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);
  });

  testWidgets('long content scrolls within a centered height cap', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host(
        contents: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
            50,
            (index) => SizedBox(height: 48, child: Text('Entry $index')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();
    final panel = tester.getRect(find.byKey(_panelKey));
    expect(panel.height, lessThanOrEqualTo((844 - 48) * .84 + 1));
    expect(panel.center.dy, closeTo(422, 1));
    await tester.drag(
      find.byKey(const ValueKey('profile-glass-dialog-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('Entry 30'), findsOneWidget);
  });

  testWidgets('Back and Escape reverse the same centered route', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host(
        contents: (context) =>
            const SizedBox(height: 100, child: Text('History')),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byKey(_panelKey), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);

    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);
  });

  testWidgets(
    'keyboard re-centers dialog in remaining viewport; reduced motion stays still',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var keyboard = 0.0;
      late StateSetter setHostState;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            setHostState = setState;
            return _host(
              keyboardInset: () => keyboard,
              reducedMotion: true,
              contents: (context) => const SizedBox(
                height: 220,
                child: TextField(
                  decoration: InputDecoration(labelText: 'Name'),
                ),
              ),
            );
          },
        ),
      );
      await tester.tap(find.text('Open profile dialog'));
      await tester.pump();
      final before = tester.getRect(find.byKey(_panelKey));
      expect(before.center.dy, closeTo(422, 1));
      setHostState(() => keyboard = 300);
      await tester.pumpAndSettle();
      final after = tester.getRect(find.byKey(_panelKey));
      expect(after.center.dy, closeTo(272, 1));
      expect(after.bottom, lessThan(844 - 300 - 24));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('nested creation result closes each dialog exactly once', (
    tester,
  ) async {
    var innerCompletions = 0;
    await tester.pumpWidget(
      _host(
        contents: (outerContext) => TextButton(
          onPressed: () async {
            final created = await showProfileGlassDialog<bool>(
              context: outerContext,
              builder: (innerContext) => TextButton(
                onPressed: () => Navigator.of(innerContext).pop(true),
                child: const Text('Create'),
              ),
            );
            innerCompletions++;
            if (created == true && outerContext.mounted) {
              Navigator.of(outerContext).pop();
            }
          },
          child: const Text('New profile'),
        ),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New profile'));
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNWidgets(2));
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);
    expect(innerCompletions, 1);
  });

  testWidgets('non-dismissible barrier leaves the dialog open', (tester) async {
    await tester.pumpWidget(
      _host(
        barrierDismissible: false,
        contents: (context) =>
            const SizedBox(height: 100, child: Text('Protected form')),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);
  });

  testWidgets('opening and closing trace the same centered scale and radius', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _host(
        contents: (context) => SizedBox(
          height: 140,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open profile dialog'));
    await tester.pump();
    final openStart = tester.getRect(find.byKey(_panelKey));
    final radiusStart = tester
        .widget<GlassSurface>(find.byKey(_panelKey))
        .borderRadius
        .topLeft
        .x;
    await tester.pump(const Duration(milliseconds: 50));
    final openMiddle = tester.getRect(find.byKey(_panelKey));
    final radiusMiddle = tester
        .widget<GlassSurface>(find.byKey(_panelKey))
        .borderRadius
        .topLeft
        .x;
    await tester.pumpAndSettle();
    final expanded = tester.getRect(find.byKey(_panelKey));
    expect(openStart.width, lessThan(openMiddle.width));
    expect(openMiddle.width, lessThan(expanded.width));
    expect(radiusStart, lessThan(radiusMiddle));
    expect(radiusMiddle, lessThan(28));
    expect(openStart.center.dx, closeTo(expanded.center.dx, 1));
    expect(openStart.center.dy, closeTo(expanded.center.dy, 1));

    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final closeMiddle = tester.getRect(find.byKey(_panelKey));
    final closeRadius = tester
        .widget<GlassSurface>(find.byKey(_panelKey))
        .borderRadius
        .topLeft
        .x;
    expect(closeMiddle.width, lessThan(expanded.width));
    expect(closeMiddle.width, greaterThan(openStart.width));
    expect(closeRadius, lessThan(28));
    expect(closeRadius, greaterThan(radiusStart));
    expect(closeMiddle.center.dx, closeTo(expanded.center.dx, 1));
    expect(closeMiddle.center.dy, closeTo(expanded.center.dy, 1));
    await tester.pumpAndSettle();
    expect(find.byKey(_panelKey), findsNothing);
  });

  testWidgets(
    'desktop dialog remains bounded and dark fill stays translucent',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 768));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final originalPalette = AppColors.palette;
      AppColors.palette = AppPalette.dark;
      addTearDown(() => AppColors.palette = originalPalette);
      await tester.pumpWidget(
        _host(
          theme: ThemeData.dark(),
          contents: (context) =>
              const SizedBox(height: 200, child: Text('Badges')),
        ),
      );
      await tester.tap(find.text('Open profile dialog'));
      await tester.pumpAndSettle();
      final panel = tester.getRect(find.byKey(_panelKey));
      expect(panel.width, closeTo(520, 1));
      expect(panel.center.dx, closeTo(512, 1));
      expect(panel.center.dy, closeTo(384, 1));
      final glass = tester.widget<GlassSurface>(find.byKey(_panelKey));
      expect(glass.fill!.a, closeTo(.50, .01));
      expect(glass.blurSigma, 14);
    },
  );
}
