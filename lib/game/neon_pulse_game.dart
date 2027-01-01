import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/input.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show KeyEventResult;

import 'audio_manager.dart';
import 'components/background.dart';
import 'components/collectible.dart';
import 'components/effects.dart';
import 'components/obstacle.dart';
import 'components/player.dart';
import 'constants.dart';
import 'score_store.dart';

/// Snapshot pushed to Flutter overlays whenever HUD-relevant values change.
@immutable
class HudSnapshot {
  const HudSnapshot({
    this.state = GameState.menu,
    this.score = 0,
    this.bestScore = 0,
    this.totalOrbs = 0,
    this.level = 1,
    this.combo = 1,
    this.comboRatio = 0.0,
    this.hasShield = false,
    this.slowMoRatio = 0.0,
    this.orbsCollected = 0,
    this.nearMisses = 0,
    this.isNewBest = false,
    this.soundEnabled = true,
    this.selectedSkin = ShipSkin.pulse,
    this.difficulty = DifficultyMode.normal,
    this.levelUpFlash = 0,
  });

  final GameState state;
  final int score;
  final int bestScore;
  final int totalOrbs;
  final int level;
  final int combo;
  final double comboRatio;
  final bool hasShield;
  final double slowMoRatio;
  final int orbsCollected;
  final int nearMisses;
  final bool isNewBest;
  final bool soundEnabled;
  final ShipSkin selectedSkin;
  final DifficultyMode difficulty;
  final int levelUpFlash;
}

/// Core Flame game engine for Neon Pulse (نبض النيون).
class NeonPulseGame extends FlameGame
    with HasCollisionDetection, PanDetector, KeyboardEvents {
  NeonPulseGame({
    ScoreStore? scoreStore,
    AudioManager? audio,
  })  : scoreStore = scoreStore ?? ScoreStore(),
        audio = audio ?? AudioManager();

  final ScoreStore scoreStore;
  final AudioManager audio;
  final Random _rng = Random();

  late final NeonBackground background;
  late final PlayerShip player;

  /// Reactive HUD state read by Flutter overlays.
  final ValueNotifier<HudSnapshot> hud = ValueNotifier(const HudSnapshot());

  GameState _state = GameState.menu;
  GameState get state => _state;

  ShipSkin get selectedSkin => scoreStore.selectedSkin;
  DifficultyMode get difficulty => scoreStore.difficulty;
  bool get soundEnabled => scoreStore.soundEnabled;

  double _rawScore = 0;
  int _lastIntScore = 0;
  int _level = 1;
  int _combo = 1;
  double _comboTimer = 0;
  int _comboCharge = 0;
  int _orbsCollected = 0;
  int _nearMisses = 0;
  bool _isNewBest = false;

  double _scrollSpeed = GameConfig.baseScrollSpeed;
  double _slowMoTimer = 0;
  double _spawnTimer = 0.6;
  double _powerUpTimer = 8.5;
  double _voiceTimer = 5.0;
  double _elapsedRunTime = 0;
  double _gameOverDelay = 0;
  bool _pendingGameOver = false;

  double _shakeIntensity = 0;
  double _shakeTimer = 0;

  bool _moveLeft = false;
  bool _moveRight = false;

  double _hudSyncTimer = 0;
  int _levelUpFlash = 0;

  double get playWidth =>
      size.x > 0 ? min(size.x - GameConfig.playfieldInset * 2, GameConfig.maxPlayWidth) : 360.0;

  double get playLeft => (size.x - playWidth) / 2;
  double get playRight => playLeft + playWidth;

  bool get isSlowMoActive => _slowMoTimer > 0;

  double get currentScrollSpeed =>
      isSlowMoActive ? _scrollSpeed * GameConfig.slowMoFactor : _scrollSpeed;

  double get effectiveBackgroundSpeed {
    if (_state == GameState.menu) return GameConfig.baseScrollSpeed * 0.42;
    if (_state == GameState.paused) return 0;
    if (_state == GameState.gameOver) return GameConfig.baseScrollSpeed * 0.16;
    return currentScrollSpeed;
  }

  Color get currentPhaseAccent {
    final accents = NeonColors.phaseAccents;
    return accents[(_level - 1) % accents.length];
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await scoreStore.load();
    audio.setEnabled(scoreStore.soundEnabled);
    unawaited(audio.init());

    background = NeonBackground();
    player = PlayerShip();
    await add(background);
    await add(player);

    _syncOverlays();
    _emitHud();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded && _state == GameState.menu) {
      player.resetToCenter();
    }
  }

  void toggleSound() {
    final next = !scoreStore.soundEnabled;
    audio.setEnabled(next);
    unawaited(scoreStore.setSoundEnabled(next));
    if (next) audio.playUiTap();
    _emitHud();
  }

  void setDifficulty(DifficultyMode mode) {
    audio.playUiTap();
    unawaited(scoreStore.setDifficulty(mode));
    _emitHud();
  }

  bool selectSkin(ShipSkin skin) {
    if (!skin.isUnlocked(scoreStore.totalOrbs)) return false;
    audio.playUiTap();
    unawaited(scoreStore.setSelectedSkin(skin));
    _emitHud();
    return true;
  }

  void openHangar() {
    if (_state != GameState.menu) return;
    audio.playUiTap();
    overlays.add('hangar');
  }

  void closeHangar() {
    audio.playUiTap();
    overlays.remove('hangar');
  }

  void startGame() {
    audio.stopVoice();
    audio.playUiTap();
    _clearEntities();

    _state = GameState.playing;
    _rawScore = 0;
    _lastIntScore = 0;
    _level = 1;
    _combo = 1;
    _comboTimer = 0;
    _comboCharge = 0;
    _orbsCollected = 0;
    _nearMisses = 0;
    _isNewBest = false;
    _scrollSpeed = GameConfig.baseScrollSpeed * difficulty.speedFactor;
    _slowMoTimer = 0;
    _spawnTimer = 0.65 * difficulty.spawnFactor;
    _powerUpTimer = 8.0 + _rng.nextDouble() * 4.0;
    _voiceTimer = 1.8 + _rng.nextDouble() * 1.6;
    _elapsedRunTime = 0;
    _gameOverDelay = 0;
    _pendingGameOver = false;
    _shakeIntensity = 0;
    _shakeTimer = 0;

    player.resetToCenter();
    _safeHapticLight();
    _syncOverlays();
    _emitHud();
  }

  void pauseGame() {
    if (_state != GameState.playing) return;
    audio.stopVoice();
    audio.playUiTap();
    _state = GameState.paused;
    _syncOverlays();
    _emitHud();
  }

  void resumeGame() {
    if (_state != GameState.paused) return;
    audio.playUiTap();
    _state = GameState.playing;
    _syncOverlays();
    _emitHud();
  }

  void returnToMenu() {
    audio.stopVoice();
    audio.playUiTap();
    _clearEntities();
    _state = GameState.menu;
    _pendingGameOver = false;
    _slowMoTimer = 0;
    _shakeIntensity = 0;
    _shakeTimer = 0;
    player.resetToCenter();
    _syncOverlays();
    _emitHud();
  }

  void _clearEntities() {
    children.whereType<NeonObstacle>().toList().forEach((c) => c.removeFromParent());
    children.whereType<Collectible>().toList().forEach((c) => c.removeFromParent());
    children.whereType<FloatingScoreText>().toList().forEach((c) => c.removeFromParent());
    children.whereType<NeonShockwave>().toList().forEach((c) => c.removeFromParent());
    children.whereType<NeonParticleBurst>().toList().forEach((c) => c.removeFromParent());
  }

  void _syncOverlays() {
    overlays.clear();
    switch (_state) {
      case GameState.menu:
        overlays.add('menu');
      case GameState.playing:
        overlays.add('hud');
      case GameState.paused:
        overlays.add('hud');
        overlays.add('pause');
      case GameState.gameOver:
        overlays.add('gameOver');
    }
  }

  void _emitHud() {
    hud.value = HudSnapshot(
      state: _state,
      score: _rawScore.floor(),
      bestScore: max(scoreStore.bestScore, _rawScore.floor()),
      totalOrbs: scoreStore.totalOrbs + (_state == GameState.playing ? _orbsCollected : 0),
      level: _level,
      combo: _combo,
      comboRatio: (_comboTimer / GameConfig.comboDuration).clamp(0.0, 1.0),
      hasShield: player.hasShield,
      slowMoRatio: (_slowMoTimer / GameConfig.slowMoDuration).clamp(0.0, 1.0),
      orbsCollected: _orbsCollected,
      nearMisses: _nearMisses,
      isNewBest: _isNewBest,
      soundEnabled: scoreStore.soundEnabled,
      selectedSkin: scoreStore.selectedSkin,
      difficulty: scoreStore.difficulty,
      levelUpFlash: _levelUpFlash,
    );
  }

  @override
  void render(Canvas canvas) {
    if (_shakeTimer > 0 && _shakeIntensity > 0.2) {
      final dx = (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      final dy = (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      canvas.save();
      canvas.translate(dx, dy);
      super.render(canvas);
      canvas.restore();
    } else {
      super.render(canvas);
    }
  }

  @override
  void update(double dt) {
    final safeDt = min(dt, 0.05);
    super.update(safeDt);

    if (_shakeTimer > 0) {
      _shakeTimer = max(0, _shakeTimer - safeDt);
      _shakeIntensity *= 0.88;
    }

    if (_pendingGameOver) {
      _gameOverDelay -= safeDt;
      if (_gameOverDelay <= 0) {
        _pendingGameOver = false;
        _finalizeGameOver();
      }
      return;
    }

    if (_state != GameState.playing) return;

    if (_moveLeft && !_moveRight) {
      player.moveTargetBy(-GameConfig.playerKeyboardSpeed * safeDt);
    } else if (_moveRight && !_moveLeft) {
      player.moveTargetBy(GameConfig.playerKeyboardSpeed * safeDt);
    }

    _elapsedRunTime += safeDt;
    final targetMax = GameConfig.maxScrollSpeed * difficulty.speedFactor;
    final rampBase = GameConfig.baseScrollSpeed * difficulty.speedFactor;
    _scrollSpeed = min(
      targetMax,
      rampBase + _elapsedRunTime * GameConfig.speedRampPerSecond * difficulty.speedFactor,
    );

    if (_slowMoTimer > 0) {
      _slowMoTimer = max(0, _slowMoTimer - safeDt);
    }

    if (_comboTimer > 0) {
      _comboTimer -= safeDt;
      if (_comboTimer <= 0) {
        _combo = 1;
        _comboCharge = 0;
        _comboTimer = 0;
      }
    }

    final speedBonus = _scrollSpeed / GameConfig.baseScrollSpeed;
    _rawScore += safeDt *
        11.0 *
        speedBonus *
        difficulty.scoreMultiplier *
        (isSlowMoActive ? 0.85 : 1.0);

    final intScore = _rawScore.floor();
    final newLevel = (intScore ~/ GameConfig.levelScoreStep) + 1;
    if (newLevel > _level) {
      _level = newLevel;
      _levelUpFlash += 1;
      audio.playLevelUp();
      add(
        NeonShockwave(
          origin: Vector2(size.x / 2, size.y * 0.5),
          color: currentPhaseAccent,
          startRadius: 20,
          endRadius: max(size.x, size.y) * 0.65,
          duration: 0.55,
          strokeWidth: 4.5,
        ),
      );
      add(
        FloatingScoreText(
          origin: Vector2(size.x / 2, size.y * 0.34),
          text: 'المستوى $_level!',
          color: currentPhaseAccent,
          fontSize: 26,
          duration: 1.05,
        ),
      );
      _safeHapticMedium();
    }

    _spawnTimer -= safeDt;
    if (_spawnTimer <= 0) {
      _spawnWave();
      final speedRatio = ((_scrollSpeed - rampBase) / max(1, targetMax - rampBase))
          .clamp(0.0, 1.0);
      final interval = (GameConfig.baseSpawnInterval -
              (GameConfig.baseSpawnInterval - GameConfig.minSpawnInterval) * speedRatio) *
          difficulty.spawnFactor;
      _spawnTimer = interval * (isSlowMoActive ? 1.38 : 1.0) * (0.9 + _rng.nextDouble() * 0.22);
    }

    _powerUpTimer -= safeDt;
    if (_powerUpTimer <= 0) {
      _spawnPowerUp();
      _powerUpTimer = 10.0 + _rng.nextDouble() * 5.0;
    }

    if (selectedSkin == ShipSkin.pulse && AudioManager.didineVoiceClips.isNotEmpty) {
      if (!audio.isVoicePlaying) {
        _voiceTimer -= safeDt;
        if (_voiceTimer <= 0) {
          audio.playRandomDidineVoice();
          _voiceTimer = 3.5 + _rng.nextDouble() * 4.5;
        }
      }
    }

    _hudSyncTimer += safeDt;
    if (intScore != _lastIntScore || _hudSyncTimer >= 0.08) {
      _lastIntScore = intScore;
      _hudSyncTimer = 0;
      _emitHud();
    }
  }

  void _spawnWave() {
    final w = playWidth;
    final left = playLeft;
    const spawnY = -44.0;
    final minGap = (max(GameConfig.playerVisualSize * 3.0, 114.0) + difficulty.gapBonus)
        .clamp(96.0, w * 0.62);

    final availablePatterns = _level >= 2 ? 4 : 3;
    final roll = _rng.nextInt(availablePatterns + 1);

    if (roll == 0 || roll == 1) {
      final gapWidth = max(minGap, w * (0.37 - min(_level * 0.015, 0.08)) + difficulty.gapBonus);
      final gapLeft = left + 14 + _rng.nextDouble() * max(1, w - gapWidth - 28);
      final gapRight = gapLeft + gapWidth;
      const barH = 22.0;

      final leftW = gapLeft - left;
      final rightW = (left + w) - gapRight;

      if (leftW > 22) {
        add(
          NeonObstacle.bar(
            position: Vector2(left + leftW / 2, spawnY),
            size: Vector2(leftW, barH),
            color: NeonColors.obstacleMagenta,
          ),
        );
      }
      if (rightW > 22) {
        add(
          NeonObstacle.bar(
            position: Vector2(gapRight + rightW / 2, spawnY),
            size: Vector2(rightW, barH),
            color: NeonColors.obstacleMagenta,
          ),
        );
      }

      if (_rng.nextDouble() < 0.85) {
        add(
          Collectible(
            position: Vector2((gapLeft + gapRight) / 2, spawnY),
            type: CollectibleType.orb,
          ),
        );
      }
    } else if (roll == 2) {
      final barW = (w * (0.34 + _rng.nextDouble() * 0.12) - difficulty.gapBonus * 0.35)
          .clamp(w * 0.24, w * 0.56);
      final centerX = left + w / 2;
      final maxAmp = max(0.0, (w - barW) / 2 - 14);
      add(
        NeonObstacle.bar(
          position: Vector2(centerX, spawnY),
          size: Vector2(barW, 22),
          color: NeonColors.obstacleViolet,
          oscillateAmplitude: maxAmp * 0.85,
          oscillateSpeed: (1.7 + min(_level * 0.25, 1.4)) * difficulty.speedFactor,
          oscillatePhase: _rng.nextDouble() * pi * 2,
        ),
      );
      final orbSide = _rng.nextBool() ? -1.0 : 1.0;
      add(
        Collectible(
          position: Vector2(centerX + orbSide * w * 0.28, spawnY - 56),
          type: CollectibleType.orb,
        ),
      );
    } else if (roll == 3) {
      final barW = max(56.0, (w - minGap) * 0.72);
      final firstLeft = _rng.nextBool();
      const barH = 20.0;
      const y1 = spawnY;
      const y2 = spawnY - 125;

      add(
        NeonObstacle.bar(
          position: Vector2(
            firstLeft ? left + barW / 2 : (left + w) - barW / 2,
            y1,
          ),
          size: Vector2(barW, barH),
          color: NeonColors.obstacleCoral,
        ),
      );
      add(
        NeonObstacle.bar(
          position: Vector2(
            firstLeft ? (left + w) - barW / 2 : left + barW / 2,
            y2,
          ),
          size: Vector2(barW, barH),
          color: NeonColors.obstacleMagenta,
        ),
      );

      add(
        Collectible(
          position: Vector2(firstLeft ? left + w * 0.8 : left + w * 0.2, y1),
          type: CollectibleType.orb,
        ),
      );
      add(
        Collectible(
          position: Vector2(firstLeft ? left + w * 0.2 : left + w * 0.8, y2),
          type: CollectibleType.orb,
        ),
      );
    } else {
      final dSize = 44.0 + _rng.nextDouble() * 14.0;
      final count = _level >= 3 || difficulty == DifficultyMode.hard ? 2 : 1;
      if (count == 1) {
        final cx = left + 56 + _rng.nextDouble() * max(1, w - 112);
        add(
          NeonObstacle.diamond(
            position: Vector2(cx, spawnY),
            diameter: dSize,
            color: NeonColors.obstacleCoral,
            rotationSpeed: (_rng.nextBool() ? 1 : -1) * (2.2 + _rng.nextDouble() * 1.4),
            oscillateAmplitude: min(65, w * 0.16),
            oscillateSpeed: 1.7 * difficulty.speedFactor,
            oscillatePhase: _rng.nextDouble() * pi * 2,
          ),
        );
      } else {
        add(
          NeonObstacle.diamond(
            position: Vector2(left + w * 0.25, spawnY),
            diameter: dSize,
            color: NeonColors.obstacleCoral,
            rotationSpeed: 2.6,
          ),
        );
        add(
          NeonObstacle.diamond(
            position: Vector2(left + w * 0.75, spawnY - 40),
            diameter: dSize,
            color: NeonColors.obstacleViolet,
            rotationSpeed: -2.6,
          ),
        );
        add(
          Collectible(
            position: Vector2(left + w * 0.5, spawnY - 20),
            type: CollectibleType.orb,
          ),
        );
      }
    }
  }

  void _spawnPowerUp() {
    final x = playLeft + 44 + _rng.nextDouble() * max(1, playWidth - 88);
    final spawnShield = !player.hasShield && _rng.nextDouble() < 0.62;
    add(
      Collectible(
        position: Vector2(x, -90),
        type: spawnShield ? CollectibleType.shield : CollectibleType.slowMo,
      ),
    );
  }

  void _bumpCombo() {
    _comboTimer = GameConfig.comboDuration;
    _comboCharge += 1;
    if (_combo < GameConfig.maxComboMultiplier && _comboCharge >= 2) {
      _combo += 1;
      _comboCharge = 0;
    }
  }

  void onCollectiblePicked(Collectible item) {
    final origin = item.position.clone();
    switch (item.type) {
      case CollectibleType.orb:
        _orbsCollected += 1;
        _bumpCombo();
        final pts = (GameConfig.orbBasePoints * _combo * difficulty.scoreMultiplier).round();
        _rawScore += pts;
        audio.playOrb();
        if (selectedSkin == ShipSkin.pulse) {
          audio.playRandomDidineVoice();
        }
        add(
          NeonParticleBurst(
            origin: origin,
            color: NeonColors.orbGold,
            count: 10,
            minSpeed: 50,
            maxSpeed: 170,
          ),
        );
        add(
          FloatingScoreText(
            origin: origin,
            text: '+$pts',
            color: NeonColors.orbGold,
            fontSize: 16,
          ),
        );
        _safeHapticLight();
      case CollectibleType.shield:
        player.activateShield();
        audio.playShieldPickup();
        add(
          NeonShockwave(
            origin: origin,
            color: NeonColors.shieldEmerald,
            startRadius: 12,
            endRadius: 68,
          ),
        );
        add(
          NeonParticleBurst(
            origin: origin,
            color: NeonColors.shieldEmerald,
            count: 16,
          ),
        );
        add(
          FloatingScoreText(
            origin: origin,
            text: 'درع طاقة!',
            color: NeonColors.shieldEmerald,
            fontSize: 18,
          ),
        );
        _safeHapticMedium();
      case CollectibleType.slowMo:
        _slowMoTimer = GameConfig.slowMoDuration;
        audio.playSlowMo();
        add(
          NeonShockwave(
            origin: origin,
            color: NeonColors.slowMoPurple,
            startRadius: 12,
            endRadius: 120,
            duration: 0.5,
          ),
        );
        add(
          NeonParticleBurst(
            origin: origin,
            color: NeonColors.slowMoPurple,
            count: 16,
          ),
        );
        add(
          FloatingScoreText(
            origin: origin,
            text: 'تباطؤ الزمن!',
            color: NeonColors.slowMoPurple,
            fontSize: 18,
          ),
        );
        _safeHapticMedium();
    }
    _emitHud();
  }

  void triggerNearMiss(NeonObstacle obstacle) {
    _nearMisses += 1;
    _bumpCombo();
    final pts = (GameConfig.nearMissBasePoints * _combo * difficulty.scoreMultiplier).round();
    _rawScore += pts;
    audio.playNearMiss();

    final mid = Vector2(
      (player.position.x + obstacle.position.x.clamp(player.position.x - 36, player.position.x + 36)) / 2,
      player.position.y - 12,
    );
    add(
      NeonParticleBurst(
        origin: mid,
        color: selectedSkin.primary,
        count: 8,
        minSpeed: 80,
        maxSpeed: 200,
        lifetime: 0.34,
      ),
    );
    add(
      FloatingScoreText(
        origin: Vector2(player.position.x, player.position.y - 36),
        text: 'قريب! +$pts',
        color: selectedSkin.primary,
        fontSize: 16,
      ),
    );
    _triggerShake(3.2, 0.14);
    _safeHapticLight();
    _emitHud();
  }

  void onObstacleCleared() {
    _rawScore += 3 * difficulty.scoreMultiplier;
  }

  void onPlayerHitObstacle(NeonObstacle obstacle) {
    final pos = player.position.clone();
    if (player.hasShield) {
      player.consumeShield();
      audio.playShieldBreak();
      add(
        NeonShockwave(
          origin: pos,
          color: NeonColors.shieldEmerald,
          startRadius: 20,
          endRadius: 110,
          duration: 0.42,
          strokeWidth: 5.0,
        ),
      );
      add(
        NeonParticleBurst(
          origin: pos,
          color: NeonColors.shieldEmerald,
          count: 24,
          maxSpeed: 290,
        ),
      );
      add(
        FloatingScoreText(
          origin: Vector2(pos.x, pos.y - 42),
          text: 'تم الصد!',
          color: NeonColors.shieldEmerald,
          fontSize: 19,
        ),
      );
      obstacle.removeFromParent();
      _triggerShake(8.0, 0.25);
      _safeHapticHeavy();
      _emitHud();
      return;
    }

    player.isAlive = false;
    audio.playGameOver(isDidine: selectedSkin == ShipSkin.pulse);
    _triggerShake(14.0, 0.42);
    _safeHapticHeavy();

    add(
      NeonShockwave(
        origin: pos,
        color: NeonColors.obstacleMagenta,
        startRadius: 14,
        endRadius: 145,
        duration: 0.48,
        strokeWidth: 5.5,
      ),
    );
    add(
      NeonShockwave(
        origin: pos,
        color: selectedSkin.primary,
        startRadius: 8,
        endRadius: 95,
        duration: 0.36,
        strokeWidth: 3.5,
      ),
    );
    add(
      NeonParticleBurst(
        origin: pos,
        color: selectedSkin.primary,
        count: 26,
        minSpeed: 80,
        maxSpeed: 340,
        lifetime: 0.65,
      ),
    );
    add(
      NeonParticleBurst(
        origin: pos,
        color: NeonColors.obstacleMagenta,
        count: 20,
        minSpeed: 60,
        maxSpeed: 280,
        lifetime: 0.6,
      ),
    );

    _pendingGameOver = true;
    _gameOverDelay = 0.48;
  }

  Future<void> _finalizeGameOver() async {
    final finalScore = _rawScore.floor();
    _isNewBest = await scoreStore.recordRun(
      score: finalScore,
      orbsCollected: _orbsCollected,
    );
    _state = GameState.gameOver;
    _syncOverlays();
    _emitHud();
  }

  void _triggerShake(double intensity, double duration) {
    _shakeIntensity = max(_shakeIntensity, intensity);
    _shakeTimer = max(_shakeTimer, duration);
  }

  void _safeHapticLight() {
    if (!kIsWeb) {
      HapticFeedback.lightImpact();
    }
  }

  void _safeHapticMedium() {
    if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }
  }

  void _safeHapticHeavy() {
    if (!kIsWeb) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (_state != GameState.playing) return;
    player.moveTargetBy(info.delta.global.x * 1.12);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    _moveLeft = keysPressed.contains(LogicalKeyboardKey.arrowLeft) ||
        keysPressed.contains(LogicalKeyboardKey.keyA);
    _moveRight = keysPressed.contains(LogicalKeyboardKey.arrowRight) ||
        keysPressed.contains(LogicalKeyboardKey.keyD);

    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
        if (_state == GameState.playing) {
          pauseGame();
          return KeyEventResult.handled;
        } else if (_state == GameState.paused) {
          resumeGame();
          return KeyEventResult.handled;
        }
      } else if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
        if (_state == GameState.menu || _state == GameState.gameOver) {
          startGame();
          return KeyEventResult.handled;
        }
      }
    }
    return KeyEventResult.handled;
  }

  @override
  void onRemove() {
    audio.dispose();
    hud.dispose();
    super.onRemove();
  }
}
