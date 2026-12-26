import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Synthesized arcade SFX manager with low-latency playback and safe fallbacks.
class AudioManager {
  AudioManager({this.enabled = true});

  bool enabled;

  // Small pool per hot event so rapid pickups never clip each other.
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;
  bool _initialized = false;

  void setEnabled(bool value) {
    enabled = value;
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      for (var i = 0; i < 4; i++) {
        final player = AudioPlayer();
        await player
            .setPlayerMode(PlayerMode.lowLatency)
            .timeout(const Duration(seconds: 2));
        _pool.add(player);
      }
    } catch (_) {
      // Gracefully ignore audio backend failures (e.g., headless test runners).
      _pool.clear();
    }
  }

  void _play(String file, {double volume = 0.7}) {
    if (!enabled || _pool.isEmpty) return;
    try {
      final player = _pool[_poolIndex % _pool.length];
      _poolIndex += 1;
      unawaited(
        player
            .stop()
            .then((_) => player.setVolume(volume))
            .then((_) => player.play(AssetSource('audio/$file')))
            .catchError((_) {}),
      );
    } catch (_) {
      // Keep gameplay uninterrupted if platform audio rejects a call.
    }
  }

  void playOrb() => _play('orb.wav', volume: 0.62);
  void playNearMiss() => _play('near_miss.wav', volume: 0.58);
  void playShieldPickup() => _play('shield_pickup.wav', volume: 0.72);
  void playShieldBreak() => _play('shield_break.wav', volume: 0.78);
  void playSlowMo() => _play('slowmo.wav', volume: 0.68);
  void playLevelUp() => _play('level_up.wav', volume: 0.72);
  void playGameOver() => _play('game_over.wav', volume: 0.76);
  void playUiTap() => _play('ui_tap.wav', volume: 0.45);

  void dispose() {
    for (final player in _pool) {
      unawaited(player.dispose().catchError((_) {}));
    }
    _pool.clear();
  }
}
