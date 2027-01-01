import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

/// Synthesized arcade SFX and character voice manager with MP3 support.
class AudioManager {
  AudioManager({this.enabled = true});

  /// Random voice clips played while playing as Didine (placed in assets/audio/).
  static const List<String> didineVoiceClips = [
    // Add uploaded MP3 filenames here, e.g. 'didine_1.mp3', 'didine_2.mp3'.
  ];

  /// Optional crash melody played on collision when playing as Didine.
  static const String? didineCrashClip = null;

  bool enabled;

  final Random _rng = Random();
  final List<AudioPlayer> _pool = [];
  AudioPlayer? _voicePlayer;
  int _poolIndex = 0;
  int _lastVoiceIndex = -1;
  bool _initialized = false;

  void setEnabled(bool value) {
    enabled = value;
    if (!value) {
      stopVoice();
    }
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
      _voicePlayer = AudioPlayer();
    } catch (_) {
      // Gracefully ignore audio backend failures (e.g., headless test runners).
      _pool.clear();
      _voicePlayer = null;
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

  /// Plays a random Didine MP3 voice clip (avoiding repeating the exact last clip).
  void playRandomDidineVoice() {
    if (!enabled || didineVoiceClips.isEmpty || _voicePlayer == null) return;
    var index = _rng.nextInt(didineVoiceClips.length);
    if (didineVoiceClips.length > 1 && index == _lastVoiceIndex) {
      index = (index + 1 + _rng.nextInt(didineVoiceClips.length - 1)) %
          didineVoiceClips.length;
    }
    _lastVoiceIndex = index;
    final clip = didineVoiceClips[index];
    try {
      unawaited(
        _voicePlayer!
            .stop()
            .then((_) => _voicePlayer!.setVolume(0.9))
            .then((_) => _voicePlayer!.play(AssetSource('audio/$clip')))
            .catchError((_) {}),
      );
    } catch (_) {}
  }

  void stopVoice() {
    final vp = _voicePlayer;
    if (vp == null) return;
    try {
      unawaited(vp.stop().catchError((_) {}));
    } catch (_) {}
  }

  void playOrb() => _play('orb.wav', volume: 0.62);
  void playNearMiss() => _play('near_miss.wav', volume: 0.58);
  void playShieldPickup() => _play('shield_pickup.wav', volume: 0.72);
  void playShieldBreak() => _play('shield_break.wav', volume: 0.78);
  void playSlowMo() => _play('slowmo.wav', volume: 0.68);
  void playLevelUp() => _play('level_up.wav', volume: 0.72);
  void playUiTap() => _play('ui_tap.wav', volume: 0.45);

  void playGameOver({bool isDidine = false}) {
    stopVoice();
    final crashClip = didineCrashClip;
    if (isDidine && crashClip != null && _voicePlayer != null && enabled) {
      try {
        unawaited(
          _voicePlayer!
              .stop()
              .then((_) => _voicePlayer!.setVolume(0.95))
              .then((_) => _voicePlayer!.play(AssetSource('audio/$crashClip')))
              .catchError((_) {}),
        );
        return;
      } catch (_) {}
    }
    _play('game_over.wav', volume: 0.76);
  }

  void dispose() {
    for (final player in _pool) {
      unawaited(player.dispose().catchError((_) {}));
    }
    _pool.clear();
    if (_voicePlayer != null) {
      unawaited(_voicePlayer!.dispose().catchError((_) {}));
      _voicePlayer = null;
    }
  }
}
