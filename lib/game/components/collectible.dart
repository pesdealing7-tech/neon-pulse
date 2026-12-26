import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../constants.dart';
import '../neon_pulse_game.dart';

enum CollectibleType {
  orb,
  shield,
  slowMo,
}

/// Glowing collectibles: energy orbs for score/combo, shields, and slow-motion pulses.
class Collectible extends PositionComponent
    with HasGameReference<NeonPulseGame>, CollisionCallbacks {
  Collectible({
    required Vector2 position,
    required this.type,
    this.speedMultiplier = 1.0,
  }) : super(
          position: position,
          size: Vector2.all(type == CollectibleType.orb ? 24 : 30),
          anchor: Anchor.center,
          priority: 6,
        );

  final CollectibleType type;
  final double speedMultiplier;
  double _time = 0;
  bool collected = false;

  Color get color {
    switch (type) {
      case CollectibleType.orb:
        return NeonColors.orbGold;
      case CollectibleType.shield:
        return NeonColors.shieldEmerald;
      case CollectibleType.slowMo:
        return NeonColors.slowMoPurple;
    }
  }

  @override
  Future<void> onLoad() async {
    add(CircleHitbox(radius: size.x * 0.52, anchor: Anchor.center, position: size / 2));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    if (game.state != GameState.playing) return;

    position.y += game.currentScrollSpeed * speedMultiplier * dt;
    if (position.y > game.size.y + 60) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final pulse = 1.0 + 0.14 * sin(_time * 6.5);
    final baseRadius = (type == CollectibleType.orb ? 7.5 : 10.5) * pulse;
    final c = color;

    // Soft outer halo.
    final haloPaint = Paint()
      ..color = c.withValues(alpha: 0.34)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(center, baseRadius * 1.45, haloPaint);

    // Rotating orbital ring for power-ups.
    if (type != CollectibleType.orb) {
      final ringPaint = Paint()
        ..color = c.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, baseRadius + 4.5, ringPaint);
    }

    if (type == CollectibleType.orb) {
      final orbPaint = Paint()..color = c;
      final corePaint = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawCircle(center, baseRadius, orbPaint);
      canvas.drawCircle(center, baseRadius * 0.48, corePaint);
    } else if (type == CollectibleType.shield) {
      // Glowing shield hexagon.
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final angle = -pi / 2 + i * (pi / 3) + _time * 1.1;
        final pt = Offset(
          center.dx + cos(angle) * baseRadius,
          center.dy + sin(angle) * baseRadius,
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = c.withValues(alpha: 0.32));
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawCircle(center, 3.2, Paint()..color = const Color(0xFFFFFFFF));
    } else {
      // Slow-motion hourglass / diamond clock icon.
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(_time * 1.5);
      final r = baseRadius * 0.85;
      final diamond = Path()
        ..moveTo(0, -r)
        ..lineTo(r * 0.8, 0)
        ..lineTo(0, r)
        ..lineTo(-r * 0.8, 0)
        ..close();
      canvas.drawPath(diamond, Paint()..color = c.withValues(alpha: 0.36));
      canvas.drawPath(
        diamond,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3,
      );
      canvas.restore();
      canvas.drawCircle(center, 2.8, Paint()..color = const Color(0xFFFFFFFF));
    }
  }
}
