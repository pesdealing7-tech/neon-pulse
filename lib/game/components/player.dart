import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/flame.dart';

import '../constants.dart';
import '../neon_pulse_game.dart';
import 'collectible.dart';
import 'obstacle.dart';

/// Fallback neon silhouette drawn before portrait sprites finish loading.
void drawShipSkin(Canvas canvas, ShipSkin skin, {double flicker = 1.0}) {
  final flamePath = Path()
    ..moveTo(-5.5, 11)
    ..lineTo(0, 11 + 16 * flicker)
    ..lineTo(5.5, 11)
    ..close();
  canvas.drawPath(
    flamePath,
    Paint()
      ..color = skin.accent.withValues(alpha: 0.72)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  canvas.drawPath(
    flamePath,
    Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9),
  );

  final shipPath = Path()
    ..moveTo(0, -21)
    ..lineTo(17, 15)
    ..lineTo(6, 9)
    ..lineTo(0, 13)
    ..lineTo(-6, 9)
    ..lineTo(-17, 15)
    ..close();

  canvas.drawPath(
    shipPath,
    Paint()
      ..color = skin.primary.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
  );
  canvas.drawPath(shipPath, Paint()..color = skin.hull);
  canvas.drawPath(
    shipPath,
    Paint()
      ..color = skin.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round,
  );
}

class _TrailPoint {
  _TrailPoint(this.x, this.y);
  final double x;
  double y;
}

/// Player vehicle rendering the selected character portrait with neon aura,
/// thruster exhaust ribbon, smooth banking, shield ring, and fair hitbox.
class PlayerShip extends PositionComponent
    with HasGameReference<NeonPulseGame>, CollisionCallbacks {
  PlayerShip()
      : super(
          size: Vector2.all(GameConfig.playerVisualSize),
          anchor: Anchor.center,
          priority: 10,
        );

  final Map<ShipSkin, Image> _sprites = {};
  final List<_TrailPoint> _trail = [];
  double _trailTimer = 0;
  double _time = 0;
  double _tilt = 0;
  double _targetX = 0;
  double _invulnerableTimer = 0;

  bool isAlive = true;
  bool hasShield = false;

  bool get isInvulnerable => _invulnerableTimer > 0;

  @override
  Future<void> onLoad() async {
    add(
      CircleHitbox(
        radius: GameConfig.playerHitboxRadius,
        position: size / 2,
        anchor: Anchor.center,
      ),
    );
    resetToCenter();
    unawaited(_preloadSprites());
  }

  Future<void> _preloadSprites() async {
    for (final skin in ShipSkin.values) {
      try {
        final img = await Flame.images.load(skin.flameImageKey);
        _sprites[skin] = img;
      } catch (_) {
        // Keep graceful fallback silhouette if image fails to load in tests.
      }
    }
  }

  void resetToCenter() {
    isAlive = true;
    hasShield = false;
    _invulnerableTimer = 0;
    _tilt = 0;
    _trail.clear();
    if (game.size.x > 0 && game.size.y > 0) {
      position.setValues(
        (game.playLeft + game.playRight) / 2,
        game.size.y * GameConfig.playerYRatio,
      );
      _targetX = position.x;
    }
  }

  void setTargetX(double rawX) {
    final margin = size.x * 0.56 + GameConfig.playfieldInset * 0.4;
    final minX = game.playLeft + margin;
    final maxX = game.playRight - margin;
    if (maxX >= minX) {
      _targetX = rawX.clamp(minX, maxX);
    }
  }

  void moveTargetBy(double dx) {
    setTargetX(_targetX + dx);
  }

  void activateShield() {
    hasShield = true;
  }

  void consumeShield() {
    hasShield = false;
    _invulnerableTimer = 1.35;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    if (game.size.x <= 0 || game.size.y <= 0) return;

    position.y = game.size.y * GameConfig.playerYRatio;
    if (!isAlive) return;

    if (_invulnerableTimer > 0) {
      _invulnerableTimer = max(0, _invulnerableTimer - dt);
    }

    setTargetX(_targetX);

    final prevX = position.x;
    if (game.state == GameState.menu) {
      final centerX = (game.playLeft + game.playRight) / 2;
      position.x = centerX + sin(_time * 1.4) * (game.playWidth * 0.22);
      _targetX = position.x;
    } else if (game.state == GameState.playing) {
      final t = (1 - exp(-GameConfig.playerFollowSpeed * dt)).clamp(0.0, 1.0);
      position.x += (_targetX - position.x) * t;
    }

    final vx = dt > 0 ? (position.x - prevX) / dt : 0.0;
    final targetTilt = (vx / 750.0).clamp(-0.34, 0.34);
    _tilt += (targetTilt - _tilt) * (1 - exp(-14 * dt));

    final trailSpeed = game.state == GameState.playing
        ? game.currentScrollSpeed * 0.85
        : GameConfig.baseScrollSpeed * 0.55;
    for (final pt in _trail) {
      pt.y += trailSpeed * dt;
    }
    _trail.removeWhere((pt) => pt.y > game.size.y + 40);

    _trailTimer += dt;
    if (_trailTimer >= 0.016) {
      _trailTimer = 0;
      _trail.insert(0, _TrailPoint(position.x, position.y + 18));
      if (_trail.length > 20) {
        _trail.removeLast();
      }
    }
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (!isAlive || game.state != GameState.playing) return;

    if (other is Collectible && !other.collected) {
      other.collected = true;
      game.onCollectiblePicked(other);
      other.removeFromParent();
      return;
    }

    if (other is NeonObstacle) {
      if (isInvulnerable) return;
      game.onPlayerHitObstacle(other);
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isAlive) return;

    if (isInvulnerable && ((_time * 18).floor() % 2 == 0)) {
      return;
    }

    final skin = game.selectedSkin;

    if (_trail.length > 1) {
      for (var i = 0; i < _trail.length - 1; i++) {
        final t = 1 - (i / _trail.length);
        final p1 = Offset(_trail[i].x - position.x + size.x / 2,
            _trail[i].y - position.y + size.y / 2);
        final p2 = Offset(_trail[i + 1].x - position.x + size.x / 2,
            _trail[i + 1].y - position.y + size.y / 2);
        final paint = Paint()
          ..color = (hasShield ? NeonColors.shieldEmerald : skin.primary)
              .withValues(alpha: t * t * 0.58)
          ..strokeWidth = 2.0 + t * 12.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p1, p2, paint);
      }
    }

    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(_tilt);

    final flicker = 0.8 + 0.35 * sin(_time * 42);
    final sprite = _sprites[skin];

    if (sprite != null) {
      // Glowing jet thruster flame beneath portrait.
      final flamePath = Path()
        ..moveTo(-7, 16)
        ..lineTo(0, 16 + 18 * flicker)
        ..lineTo(7, 16)
        ..close();
      canvas.drawPath(
        flamePath,
        Paint()
          ..color = skin.accent.withValues(alpha: 0.78)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        flamePath,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.92),
      );

      // Soft pulsing neon halo behind character head.
      final haloPulse = 1.0 + 0.08 * sin(_time * 5.5);
      canvas.drawCircle(
        Offset.zero,
        24.0 * haloPulse,
        Paint()
          ..color = skin.primary.withValues(alpha: 0.36)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );

      const drawSize = 54.0;
      final srcRect = Rect.fromLTWH(0, 0, sprite.width.toDouble(), sprite.height.toDouble());
      final dstRect = Rect.fromCenter(center: Offset.zero, width: drawSize, height: drawSize);
      canvas.drawImageRect(
        sprite,
        srcRect,
        dstRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      drawShipSkin(canvas, skin, flicker: flicker);
    }

    if (hasShield) {
      final pulse = 1.0 + 0.08 * sin(_time * 8.0);
      final shieldRadius = 32.0 * pulse;
      canvas.drawCircle(
        Offset.zero,
        shieldRadius,
        Paint()..color = NeonColors.shieldEmerald.withValues(alpha: 0.14),
      );
      canvas.drawCircle(
        Offset.zero,
        shieldRadius,
        Paint()
          ..color = NeonColors.shieldEmerald.withValues(alpha: 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(
        Offset.zero,
        shieldRadius,
        Paint()
          ..color = NeonColors.shieldEmerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    canvas.restore();
  }
}
