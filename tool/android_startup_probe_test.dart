// Controlled host experiment; this is not Android cold-start profiling.
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/services/audio_player_service.dart';

void main() {
  testWidgets('optional probe first-frame ordering with 150ms platform delay', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global/events'),
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.method == 'create') {
          final id = (call.arguments as Map)['playerId'];
          messenger.setMockMethodCallHandler(
            MethodChannel('xyz.luan/audioplayers/events/$id'),
            (_) async => null,
          );
        }
        if (call.method == 'stop') {
          await Future<void>.delayed(const Duration(milliseconds: 150));
        }
        return null;
      },
    );
    final samples = <Map<String, Object>>[];
    for (var i = 0; i < 5; i++) {
      final before = AudioPlayerService();
      final watch = Stopwatch()..start();
      final span = TimelineTask()
        ..start('Balnadu awaited optional audio probe');
      await tester.runAsync(before.init);
      await tester.pumpWidget(const MaterialApp(home: Text('First frame')));
      final awaited = watch.elapsedMicroseconds;
      span.finish();
      await tester.runAsync(() async {
        before.onClose();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await tester.pumpWidget(const SizedBox.shrink());
      final after = AudioPlayerService();
      Future<AudioPlayerService>? probe;
      watch.reset();
      final deferredSpan = TimelineTask()
        ..start('Balnadu first frame before optional probe');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Run the mock platform delay on the real host event loop.
        probe = tester.runAsync(after.init).then((value) => value!);
      });
      await tester.pumpWidget(const MaterialApp(home: Text('First frame')));
      final deferred = watch.elapsedMicroseconds;
      deferredSpan.finish();
      await probe;
      expect(after.isUnavailable, isFalse);
      await tester.runAsync(() async {
        after.onClose();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      samples.add({
        'sample': i + 1,
        'awaited_first_frame_us': awaited,
        'deferred_first_frame_us': deferred,
      });
    }
    final output = File(
      '.codex-review/android_performance_stability/startup_measurements.json',
    );
    output.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'scope':
            'Flutter host widget harness; minimal shell, actual AudioPlayerService, simulated 150ms platform stop; not full main or Android startup',
        'samples': samples,
      }),
    );
    debugPrint(output.readAsStringSync());
  });
}
