import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decode a real fixture before building chrome that requests remote fonts.
/// Only the page under assertion is warmed, at its production cache width.
Future<void> decodeComicFixture(
  WidgetTester tester,
  String path,
  int width,
) async {
  await tester.runAsync(() async {
    final loaded = Completer<void>();
    final stream = ResizeImage(
      AssetImage(path),
      width: width,
    ).resolve(ImageConfiguration(bundle: rootBundle, devicePixelRatio: 1));
    final listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        if (!loaded.isCompleted) loaded.complete();
      },
      onError: (Object error, StackTrace? stack) {
        if (!loaded.isCompleted) loaded.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    try {
      await loaded.future.timeout(const Duration(seconds: 10));
    } finally {
      stream.removeListener(listener);
    }
  });
}
