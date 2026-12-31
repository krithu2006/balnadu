import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import 'rules.dart';

enum Cue { step, land, tap, notice }

abstract interface class TrailSound {
  Future<void> open();
  void mix(Options options, {required bool paused});
  void play(Cue cue);
  void voice(String clip);
  Future<void> close();
}

/// Two streaming beds and one preloaded voice per short cue. Reuse players,
/// serialize bus changes and invalidate queued work as soon as focus is lost.
class ForestSound implements TrailSound {
  final _players = <String, AudioPlayer>{};
  static const _folder = 'jina_trails/home/';
  bool _closed = false, _paused = true;
  Options _options = defaults;
  int _epoch = 0;
  Future<void> _tail = Future.value();
  bool degraded = false;
  StreamSubscription<void>? _spoken;

  Future<void> _queue(Future<void> Function() fn) {
    return _tail = _tail
        .then((_) async {
          if (!_closed) await fn();
        })
        .catchError((Object _) {
          degraded = true;
        });
  }

  @override
  Future<void> open() => _queue(() async {
    await Future.wait([
      for (final name in [
        'music',
        'air',
        ...Cue.values.map((c) => c.name),
        'voice',
      ])
        _load(name),
    ]);
  });
  Future<void> _load(String name) async {
    final stream = name == 'music' || name == 'air';
    final p = _players[name] = AudioPlayer();
    await p.setAudioContext(
      AudioContext(
        android: AudioContextAndroid(
          usageType: AndroidUsageType.game,
          audioFocus: name == 'music'
              ? AndroidAudioFocus.gain
              : AndroidAudioFocus.none,
        ),
      ),
    );
    await p.setReleaseMode(stream ? ReleaseMode.loop : ReleaseMode.stop);
    if (name != 'voice') {
      await p.setSource(AssetSource('$_folder$name.${stream ? 'ogg' : 'wav'}'));
    }
    await p.setVolume(switch (name) {
      'music' => .36,
      'air' => .27,
      'tap' => .44,
      'notice' => .39,
      _ => .68,
    });
  }

  @override
  void mix(Options options, {required bool paused}) {
    _paused = paused;
    _options = options;
    final seq = ++_epoch;
    _queue(() async {
      if (paused || !options.sounds) {
        await _spoken?.cancel();
        _spoken = null;
        await _players['air']?.setVolume(.27);
      }
      for (final e in _players.entries) {
        if (seq != _epoch || _closed) return;
        final bed = e.key == 'music' || e.key == 'air';
        final active =
            !paused && (e.key == 'music' ? options.music : options.sounds);
        if (!active) {
          if (bed) {
            await e.value.pause();
          } else if (e.value.state == PlayerState.playing) {
            await e.value.stop();
          }
        } else if (bed && e.value.state != PlayerState.playing) {
          await e.value.resume();
        }
      }
    });
  }

  @override
  void play(Cue cue) {
    final seq = _epoch;
    _queue(() async {
      final p = _players[cue.name];
      if (_paused || !_options.sounds || seq != _epoch || p == null) return;
      if (p.state == PlayerState.playing) await p.stop();
      if (seq == _epoch) await p.resume();
    });
  }

  @override
  void voice(String clip) {
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(clip)) return;
    final seq = _epoch;
    _queue(() async {
      if (_paused || !_options.sounds || seq != _epoch) return;
      final air = _players['air'];
      final voice = _players['voice']!;
      await _spoken?.cancel();
      if (_closed || seq != _epoch) return;
      _spoken = voice.onPlayerComplete.listen((_) {
        _queue(() async {
          await air?.setVolume(.27);
        });
      });
      await air?.setVolume(.09);
      try {
        await voice.play(AssetSource('$_folder$clip.ogg'));
      } catch (_) {
        await air?.setVolume(.27);
        rethrow;
      }
    });
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _epoch++;
    await _tail;
    await _spoken?.cancel();
    await Future.wait(_players.values.map((p) => p.dispose()));
    _players.clear();
  }
}
