// Internal target only. The normal app never imports this launcher.
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:jain_stories_app/features/jina_trails/engine/route.dart';
import 'package:jain_stories_app/main.dart' as balnadu;

void main() {
  if (!const bool.fromEnvironment('JINA_HOME_REVIEW')) {
    throw UnsupportedError('Explicit owner build required');
  }
  WidgetsFlutterBinding.ensureInitialized();
  final probe = kProfileMode ? _Timings() : null;
  if (probe != null) SchedulerBinding.instance.addTimingsCallback(probe.frames);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TrailRoute(
        meter: probe?.measure,
        exit: () {
          if (probe != null) {
            SchedulerBinding.instance.removeTimingsCallback(probe.frames);
          }
          balnadu.main();
        },
      ),
    ),
  );
}

/// Aggregate into short numeric batches. No identifiers, input or save data.
class _Timings {
  final watch = Stopwatch()..start();
  final _values = <String, List<int>>{};
  bool ready = false;
  void _emit(Object data) =>
      debugPrintSynchronously('JINA_HOME ${jsonEncode(data)}');
  void measure(String name, int value) {
    if (name == 'sceneLoadUs') {
      ready = true;
      _emit({'readyUs': watch.elapsedMicroseconds});
    }
    if (name == 'cameraUs' || name == 'environmentUs') {
      final samples = (_values[name] ??= []);
      if (samples.length < 24) samples.add(value);
    } else {
      _emit({name: value});
    }
  }

  void frames(List<ui.FrameTiming> batch) {
    if (!ready) return;
    for (final f in batch) {
      for (final v in {
        'build': f.buildDuration.inMicroseconds,
        'raster': f.rasterDuration.inMicroseconds,
        'total': f.totalSpan.inMicroseconds,
        'vsync': f.timestampInMicroseconds(ui.FramePhase.vsyncStart),
      }.entries) {
        (_values[v.key] ??= []).add(v.value);
      }
      if (_values['build']!.length == 15) {
        _emit(_values);
        _values.clear();
      }
    }
  }
}
