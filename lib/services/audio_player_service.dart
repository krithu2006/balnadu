import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Narration playback.
///
/// Every call is fault-tolerant and the underlying [AudioPlayer] is created
/// lazily: audio is a nice-to-have, so a missing codec, a platform error, or
/// a headless environment with no plugin registered should degrade to
/// silence rather than take down the Story Reader.
class AudioPlayerService extends GetxService {
  AudioPlayer? _player;
  bool _unavailable = false;

  final RxBool isPlaying = false.obs;
  final Rx<String?> currentAssetPath = Rx<String?>(null);

  /// True when the platform gave us no usable player at all.
  bool get isUnavailable => _unavailable;

  Future<AudioPlayerService> init() async {
    // Probe the platform once up front so a missing or broken implementation
    // is discovered here rather than on the first tap. AudioPlayer starts
    // creation asynchronously, so the failure shows up on the first real
    // call rather than at construction — `stop()` is a harmless probe.
    final player = _ensurePlayer();
    if (player == null) return this;
    try {
      await player.stop();
    } catch (e) {
      debugPrint('AudioPlayerService unavailable: $e');
      _unavailable = true;
      _player = null;
    }
    return this;
  }

  AudioPlayer? _ensurePlayer() {
    if (_unavailable) return null;
    final existing = _player;
    if (existing != null) return existing;
    try {
      final player = AudioPlayer();
      player.onPlayerStateChanged.listen((state) {
        isPlaying.value = state == PlayerState.playing;
      });
      player.onPlayerComplete.listen((_) {
        isPlaying.value = false;
        currentAssetPath.value = null;
      });
      _player = player;
      return player;
    } catch (e) {
      debugPrint('AudioPlayerService unavailable: $e');
      _unavailable = true;
      return null;
    }
  }

  Future<void> playAsset(String assetPath) async {
    final player = _ensurePlayer();
    if (player == null) return;
    try {
      await player.stop();
      currentAssetPath.value = assetPath;
      await player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('AudioPlayerService.playAsset failed: $e');
      currentAssetPath.value = null;
      isPlaying.value = false;
    }
  }

  Future<void> pause() async => _guard((p) => p.pause());

  Future<void> resume() async => _guard((p) => p.resume());

  Future<void> stop() async {
    await _guard((p) => p.stop());
    currentAssetPath.value = null;
    isPlaying.value = false;
  }

  Future<void> _guard(Future<void> Function(AudioPlayer) action) async {
    final player = _ensurePlayer();
    if (player == null) return;
    try {
      await action(player);
    } catch (e) {
      debugPrint('AudioPlayerService action failed: $e');
    }
  }

  @override
  void onClose() {
    try {
      _player?.dispose();
    } catch (_) {
      // Disposing a already-broken player must not throw during teardown.
    }
    super.onClose();
  }
}
