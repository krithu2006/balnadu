import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/access.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_regions.dart';
import 'package:jain_stories_app/features/adventure/banyan_grove/grove_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _output = String.fromEnvironment(
  'BANYAN_VIDEO_FRAMES',
  defaultValue: 'build/phase10c3-flower-frames',
);

void main() {
  testWidgets('record two actual flower interactions in Flutter test time', (
    tester,
  ) async {
    final font = FontLoader('Nunito')
      ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    final heading = FontLoader('Lora')
      ..addFont(rootBundle.load('assets/fonts/Lora-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Lora-Bold.ttf'));
    final iconFile = File(
      const String.fromEnvironment(
        'FLUTTER_MATERIAL_ICONS',
        defaultValue:
            r'C:\flutter\bin\cache\artifacts\material_fonts\MaterialIcons-Regular.otf',
      ),
    );
    final icons = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconFile.readAsBytesSync())));
    await icons.load();
    await font.load();
    await heading.load();

    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundary = GlobalKey();
    final target = Directory(_output)..createSync(recursive: true);
    var frameIndex = 0;
    Future<void> frame() async {
      await tester.pump(const Duration(milliseconds: 80));
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 1);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final serial = frameIndex.toString().padLeft(4, '0');
        File(
          '${target.path}/frame-$serial.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        frameIndex++;
      });
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Nunito'),
          home: BanyanGroveScreen(
            regionId: groveRegionIds[1],
            startAtMap: true,
            profileIdOverride: 'video-review',
            isCurrentOverride: () => true,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    for (final (index, id, axis) in [
      (0, 'sumatinatha', const Offset(12, 0)),
      (1, 'padmaprabha', const Offset(0, 12)),
    ]) {
      await tester.tap(find.byKey(ValueKey('grove-station-$index')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      for (var i = 0; i < 8; i++) {
        await frame();
      }
      final cover = find.byKey(ValueKey('station-mechanic-$id'));
      final gesture = await tester.startGesture(tester.getCenter(cover));
      for (var i = 0; i < 7; i++) {
        await gesture.moveBy(axis);
        await frame();
      }
      for (var i = 0; i < 3; i++) {
        await gesture.moveBy(-axis);
        await frame();
      }
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(axis);
        await frame();
      }
      await gesture.up();
      for (var i = 0; i < 24; i++) {
        await frame();
      }
      expect(find.byKey(const ValueKey('grove-look-closer')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('grove-back')));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(tester.takeException(), isNull);
  }, skip: !banyanExpansionReview);
}
