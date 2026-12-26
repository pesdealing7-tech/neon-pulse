import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../constants.dart';
import '../neon_pulse_game.dart';
import 'collectible.dart';
import 'obstacle.dart';

/// Draws any [ShipSkin] silhouette centered at (0, 0) with radius ~20px.
void drawShipSkin(Canvas canvas, ShipSkin skin, {double flicker = 1.0}) {
  // Thruster flame.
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

  final Path shipPath;
  final Path corePath;

  switch (skin) {
    case ShipSkin.pulse:
      shipPath = Path()
        ..moveTo(0, -21)
        ..lineTo(17, 15)
        ..lineTo(6, 9)
        ..lineTo(0, 13)
        ..lineTo(-6, 9)
        ..lineTo(-17, 15)
        ..close();
      corePath = Path()
        ..moveTo(0, -10)
        ..lineTo(5.5, 4)
        ..lineTo(-5.5, 4)
        ..close();
    case ShipSkin.nova:
      shipPath = Path()
        ..moveTo(0, -22)
        ..lineTo(8, -4)
        ..lineTo(19, 10)
        ..lineTo(12, 16)
        ..lineTo(5, 8)
        ..lineTo(0, 14)
        ..lineTo(-5, 8)
        ..lineTo(-12, 16)
        ..lineTo(-19, 10)
        ..lineTo(-8, -4)
        ..close();
      corePath = Path()
        ..moveTo(0, -12)
        ..lineTo(5, 1)
        ..lineTo(0, 6)
        ..lineTo(-5, 1)
        ..close();
    case ShipSkin.phantom:
      shipPath = Path()
        ..moveTo(0, -23)
        ..lineTo(6, -6)
        ..lineTo(19, 16)
        ..lineTo(8, 12)
        ..lineTo(3, 18)
        ..lineTo(0, 11)
        ..lineTo(-3, 18)
        ..lineTo(-8, 12)
        ..lineTo(-19, 16)
        ..lineTo(-6, -6)
        ..close();
      corePath = Path()
        ..moveTo(0, -11)
        ..lineTo(4.2, 5)
        ..lineTo(0, 2)
        ..lineTo(-4.2, 5)
        ..close();
    case ShipSkin.viper:
      shipPath = Path()
        ..moveTo(0, -22)
        ..lineTo(13, -7)
        ..lineTo(18, 8)
        ..lineTo(8, 16)
        ..lineTo(0, 11)
        ..lineTo(-8, 16)
        ..lineTo(-18, 8)
        ..lineTo(-13, -7)
        ..close();
      corePath = Path()
        ..moveTo(0, -12)
        ..lineTo(7, -1)
        ..lineTo(0, 6)
        ..lineTo(-7, -1)
        ..close();
  }

  // Bloom halo.
  canvas.drawPath(
    shipPath,
    Paint()
      ..color = skin.primary.withValues(alpha: 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
  );

  // Dark metallic interior.
  canvas.drawPath(shipPath, Paint()..color = skin.hull);

  // Crisp neon outline.
  canvas.drawPath(
    shipPath,
    Paint()
      ..color = skin.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round,
  );

  // Glowing cockpit core.
  canvas.drawPath(corePath, Paint()..color = NeonColors.playerCore);
}

class _TrailPoint {
  _TrailPoint(this.x, this.y);
  final double x;
  double y;
}

/// The player-controlled neon ship with skin support, smooth banking,
/// ribbon trail, shield aura, and forgiving collision detection.
class PlayerShip extends PositionComponent
    with HasGameReference<NeonPulseGame>, CollisionCallbacks {
  PlayerShip()
      : super(
          size: Vector2.all(GameConfig.playerVisualSize),
          anchor: Anchor.center,
          priority: 10,
        );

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
    final margin = size.x * 0.52 + GameConfig.playfieldInset * 0.4;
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
    final targetTilt = (vx / 700.0).clamp(-0.42, 0.42);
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
      _trail.insert(0, _TrailPoint(position.x, position.y + 12));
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
              .withValues(alpha: t * t * 0.55)
          ..strokeWidth = 2.0 + t * 11.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p1, p2, paint);
      }
    }

    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(_tilt);

    final flicker = 0.8 + 0.35 * sin(_time * 42);
    drawShipSkin(canvas, skin, flicker: flicker);

    if (hasShield) {
      final pulse = 1.0 + 0.08 * sin(_time * 8.0);
      final shieldRadius = 28.0 * pulse;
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
