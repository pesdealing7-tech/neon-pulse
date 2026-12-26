import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../constants.dart';
import '../neon_pulse_game.dart';

enum ObstacleKind {
  bar,
  diamond,
}

/// Neon obstacle barrier or rotating diamond hazard.
class NeonObstacle extends PositionComponent
    with HasGameReference<NeonPulseGame>, CollisionCallbacks {
  NeonObstacle.bar({
    required Vector2 position,
    required Vector2 size,
    this.color = NeonColors.obstacleMagenta,
    this.speedMultiplier = 1.0,
    this.oscillateAmplitude = 0.0,
    this.oscillateSpeed = 0.0,
    this.oscillatePhase = 0.0,
  })  : kind = ObstacleKind.bar,
        _baseX = position.x,
        super(
          position: position,
          size: size,
          anchor: Anchor.center,
          priority: 5,
        );

  NeonObstacle.diamond({
    required Vector2 position,
    required double diameter,
    this.color = NeonColors.obstacleCoral,
    this.speedMultiplier = 1.0,
    this.rotationSpeed = 2.2,
    this.oscillateAmplitude = 0.0,
    this.oscillateSpeed = 0.0,
    this.oscillatePhase = 0.0,
  })  : kind = ObstacleKind.diamond,
        _baseX = position.x,
        super(
          position: position,
          size: Vector2.all(diameter),
          anchor: Anchor.center,
          priority: 5,
        );

  final ObstacleKind kind;
  final Color color;
  final double speedMultiplier;
  final double oscillateAmplitude;
  final double oscillateSpeed;
  final double oscillatePhase;
  double rotationSpeed = 0;

  final double _baseX;
  double _time = 0;
  bool nearMissAwarded = false;
  bool passedPlayer = false;

  @override
  Future<void> onLoad() async {
    if (kind == ObstacleKind.bar) {
      // Slightly forgiving hitbox inset by 2px so visual edge grazes feel fair.
      add(
        RectangleHitbox(
          size: Vector2(max(8, size.x - 4), max(8, size.y - 4)),
          position: Vector2(size.x / 2, size.y / 2),
          anchor: Anchor.center,
        ),
      );
    } else {
      final half = size.x * 0.42;
      add(
        PolygonHitbox(
          [
            Vector2(size.x / 2, size.y / 2 - half),
            Vector2(size.x / 2 + half, size.y / 2),
            Vector2(size.x / 2, size.y / 2 + half),
            Vector2(size.x / 2 - half, size.y / 2),
          ],
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.state != GameState.playing) return;

    _time += dt;
    final slowFactor = game.isSlowMoActive ? GameConfig.slowMoFactor : 1.0;

    position.y += game.currentScrollSpeed * speedMultiplier * dt;

    if (oscillateAmplitude > 0) {
      final minX = game.playLeft + size.x / 2 + 6;
      final maxX = game.playRight - size.x / 2 - 6;
      final rawX = _baseX +
          sin(_time * oscillateSpeed * slowFactor + oscillatePhase) *
              oscillateAmplitude;
      position.x = rawX.clamp(min(minX, maxX), max(minX, maxX));
    }

    if (kind == ObstacleKind.diamond) {
      angle += rotationSpeed * slowFactor * dt;
    }

    // Check near-miss & pass rewards.
    final player = game.player;
    if (!nearMissAwarded && player.isAlive && !player.isInvulnerable) {
      final dy = (position.y - player.position.y).abs();
      final verticalBand = size.y / 2 + GameConfig.playerHitboxRadius + 16;
      if (dy < verticalBand) {
        final dx = (position.x - player.position.x).abs();
        final edgeGap = dx - (size.x / 2 + GameConfig.playerHitboxRadius);
        if (edgeGap > 0 && edgeGap < 34) {
          nearMissAwarded = true;
          game.triggerNearMiss(this);
        }
      }
    }

    if (!passedPlayer && position.y - size.y / 2 > player.position.y + 18) {
      passedPlayer = true;
      game.onObstacleCleared();
    }

    if (position.y > game.size.y + size.y + 80) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final pulse = 0.85 + 0.15 * sin(_time * 7.0);
    if (kind == ObstacleKind.bar) {
      final rect = Rect.fromLTWH(0, 0, size.x, size.y);
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(size.y / 2));

      // Outer neon bloom.
      canvas.drawRRect(
        rrect.inflate(2.5),
        Paint()
          ..color = color.withValues(alpha: 0.34 * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );

      // Dark translucent body so core stands out brightly.
      canvas.drawRRect(
        rrect,
        Paint()..color = Color.lerp(const Color(0xFF1A0718), color, 0.38)!,
      );

      // Vivid neon border.
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );

      // Crisp bright inner laser core line.
      final coreY = size.y / 2;
      final pad = min(10.0, size.x * 0.18);
      canvas.drawLine(
        Offset(pad, coreY),
        Offset(size.x - pad, coreY),
        Paint()
          ..color = Color.lerp(color, const Color(0xFFFFFFFF), 0.78)!
          ..strokeWidth = max(2.2, size.y * 0.22)
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final c = Offset(size.x / 2, size.y / 2);
      final r = size.x * 0.44;
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r, c.dy)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.36 * pulse)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawPath(
        path,
        Paint()..color = Color.lerp(const Color(0xFF1E0810), color, 0.42)!,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
      canvas.drawCircle(
        c,
        r * 0.26,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9),
      );
    }
  }
}
