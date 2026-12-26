import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle, FontWeight, TextDirection;

class _Particle {
  _Particle({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.life,
    required this.color,
  }) : maxLife = life;

  final Vector2 position;
  final Vector2 velocity;
  final double radius;
  final double maxLife;
  double life;
  final Color color;
}

/// Lightweight glowing burst of neon sparks.
class NeonParticleBurst extends Component {
  NeonParticleBurst({
    required Vector2 origin,
    required Color color,
    int count = 14,
    double minSpeed = 70,
    double maxSpeed = 240,
    double minRadius = 2.0,
    double maxRadius = 4.8,
    double lifetime = 0.48,
    Random? random,
  }) : super(priority: 15) {
    final rng = random ?? Random();
    for (var i = 0; i < count; i++) {
      final angle = rng.nextDouble() * pi * 2;
      final speed = minSpeed + rng.nextDouble() * (maxSpeed - minSpeed);
      final radius = minRadius + rng.nextDouble() * (maxRadius - minRadius);
      final life = lifetime * (0.65 + rng.nextDouble() * 0.55);
      _particles.add(
        _Particle(
          position: origin.clone(),
          velocity: Vector2(cos(angle) * speed, sin(angle) * speed),
          radius: radius,
          life: life,
          color: color,
        ),
      );
    }
  }

  final List<_Particle> _particles = [];

  @override
  void update(double dt) {
    super.update(dt);
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
        continue;
      }
      p.position.addScaled(p.velocity, dt);
      p.velocity.scale(0.94);
    }
    if (_particles.isEmpty) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    for (final p in _particles) {
      final t = (p.life / p.maxLife).clamp(0.0, 1.0);
      final glowPaint = Paint()
        ..color = p.color.withValues(alpha: t * 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      final corePaint = Paint()
        ..color = Color.lerp(p.color, const Color(0xFFFFFFFF), t * 0.55)!
            .withValues(alpha: t);
      final r = p.radius * (0.4 + 0.6 * t);
      canvas.drawCircle(Offset(p.position.x, p.position.y), r * 1.9, glowPaint);
      canvas.drawCircle(Offset(p.position.x, p.position.y), r, corePaint);
    }
  }
}

/// Expanding neon shockwave ring for impacts, shield breaks, and pickups.
class NeonShockwave extends PositionComponent {
  NeonShockwave({
    required Vector2 origin,
    required this.color,
    this.startRadius = 10,
    this.endRadius = 72,
    this.duration = 0.38,
    this.strokeWidth = 4.0,
  }) : super(position: origin.clone(), priority: 14);

  final Color color;
  final double startRadius;
  final double endRadius;
  final double duration;
  final double strokeWidth;

  double _elapsed = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final eased = 1 - pow(1 - t, 3).toDouble();
    final radius = startRadius + (endRadius - startRadius) * eased;
    final alpha = 1 - t;

    final glowPaint = Paint()
      ..color = color.withValues(alpha: alpha * 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * (1.8 - t)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final corePaint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, strokeWidth * (1 - t * 0.6));

    canvas.drawCircle(Offset.zero, radius, glowPaint);
    canvas.drawCircle(Offset.zero, radius, corePaint);
  }
}

/// Floating neon score / bonus text popup.
class FloatingScoreText extends PositionComponent {
  FloatingScoreText({
    required Vector2 origin,
    required this.text,
    required this.color,
    this.fontSize = 18,
    this.duration = 0.78,
  }) : super(position: origin.clone(), anchor: Anchor.center, priority: 20);

  final String text;
  final Color color;
  final double fontSize;
  final double duration;

  double _elapsed = 0;
  late final TextPainter _painter;

  @override
  Future<void> onLoad() async {
    _painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.9), blurRadius: 10),
          ],
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= 58 * dt;
    if (_elapsed >= duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / duration).clamp(0.0, 1.0);
    final alpha = t < 0.25 ? t / 0.25 : 1 - ((t - 0.25) / 0.75);
    final scale = t < 0.2 ? 0.8 + t * 1.4 : 1.08 - (t - 0.2) * 0.14;

    canvas.save();
    canvas.scale(scale);
    canvas.saveLayer(
      Rect.fromCenter(
        center: Offset.zero,
        width: _painter.width + 40,
        height: _painter.height + 40,
      ),
      Paint()..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
    );
    _painter.paint(canvas, Offset(-_painter.width / 2, -_painter.height / 2));
    canvas.restore();
    canvas.restore();
  }
}
