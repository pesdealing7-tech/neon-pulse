import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

/// Synthesized arcade SFX and character voice manager with MP3 support.
class AudioManager {
  AudioManager({this.enabled = true});

  /// Random voice clips played while playing as Didine (placed in assets/audio/).
  static const List<String> didineVoiceClips = [
    'didine_1.mp3',
    'didine_2.mp3',
  ];

  /// Crash melody played on fatal collision when playing as Didine.
  static const String didineCrashClip = 'didine_crash.mp3';

  static final AudioContext _sfxContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  static final AudioContext _voiceContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.playback,
      options: {AVAudioSessionOptions.mixWithOthers},
    ),
  );

  bool enabled;

  final Random _rng = Random();
  final List<AudioPlayer> _pool = [];
  AudioPlayer? _voicePlayer;
  StreamSubscription<void>? _voiceCompleteSub;
  bool _isVoicePlaying = false;
  int _poolIndex = 0;
  int _lastVoiceIndex = -1;
  bool _initialized = false;

  bool get isVoicePlaying => _isVoicePlaying;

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
            .setAudioContext(_sfxContext)
            .timeout(const Duration(seconds: 2));
        await player
            .setPlayerMode(PlayerMode.lowLatency)
            .timeout(const Duration(seconds: 2));
        _pool.add(player);
      }
      final vp = AudioPlayer();
      await vp
          .setAudioContext(_voiceContext)
          .timeout(const Duration(seconds: 2));
      _voiceCompleteSub = vp.onPlayerComplete.listen((_) {
        _isVoicePlaying = false;
      });
      _voicePlayer = vp;
    } catch (_) {
      // Gracefully ignore audio backend failures (e.g., headless test runners).
      _pool.clear();
      _voicePlayer = null;
      _isVoicePlaying = false;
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

  /// Plays a random Didine MP3 clip if one isn't already playing.
  void playRandomDidineVoice() {
    if (!enabled ||
        didineVoiceClips.isEmpty ||
        _voicePlayer == null ||
        _isVoicePlaying) {
      return;
    }
    var index = _rng.nextInt(didineVoiceClips.length);
    if (didineVoiceClips.length > 1 && index == _lastVoiceIndex) {
      index = (index + 1 + _rng.nextInt(didineVoiceClips.length - 1)) %
          didineVoiceClips.length;
    }
    _lastVoiceIndex = index;
    final clip = didineVoiceClips[index];
    _isVoicePlaying = true;
    try {
      unawaited(
        _voicePlayer!
            .stop()
            .then((_) => _voicePlayer!.setVolume(0.95))
            .then((_) => _voicePlayer!.play(AssetSource('audio/$clip')))
            .catchError((_) {
          _isVoicePlaying = false;
        }),
      );
    } catch (_) {
      _isVoicePlaying = false;
    }
  }

  void stopVoice() {
    _isVoicePlaying = false;
    final vp = _voicePlayer;
    if (vp == null) return;
    try {
      unawaited(vp.stop().catchError((_) {}));
    } catch (_) {}
  }

  void playOrb() => _play('orb.wav', volume: 0.48);
  void playNearMiss() => _play('near_miss.wav', volume: 0.48);
  void playShieldPickup() => _play('shield_pickup.wav', volume: 0.65);
  void playShieldBreak() => _play('shield_break.wav', volume: 0.72);
  void playSlowMo() => _play('slowmo.wav', volume: 0.62);
  void playLevelUp() => _play('level_up.wav', volume: 0.65);
  void playUiTap() => _play('ui_tap.wav', volume: 0.42);

  void playGameOver({bool isDidine = false}) {
    stopVoice();
    if (isDidine && _voicePlayer != null && enabled) {
      _isVoicePlaying = true;
      try {
        unawaited(
          _voicePlayer!
              .stop()
              .then((_) => _voicePlayer!.setVolume(0.95))
              .then((_) => _voicePlayer!.play(AssetSource('audio/$didineCrashClip')))
              .catchError((_) {
            _isVoicePlaying = false;
          }),
        );
        return;
      } catch (_) {
        _isVoicePlaying = false;
      }
    }
    _play('game_over.wav', volume: 0.76);
  }

  void dispose() {
    unawaited(_voiceCompleteSub?.cancel());
    _voiceCompleteSub = null;
    for (final player in _pool) {
      unawaited(player.dispose().catchError((_) {}));
    }
    _pool.clear();
    if (_voicePlayer != null) {
      unawaited(_voicePlayer!.dispose().catchError((_) {}));
      _voicePlayer = null;
    }
    _isVoicePlaying = false;
  }
}
