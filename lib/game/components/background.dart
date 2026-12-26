import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../constants.dart';
import '../neon_pulse_game.dart';

class _Star {
  _Star({
    required this.xRatio,
    required this.y,
    required this.radius,
    required this.speedFactor,
    required this.alpha,
    required this.twinkleOffset,
  });

  double xRatio;
  double y;
  final double radius;
  final double speedFactor;
  final double alpha;
  final double twinkleOffset;
}

/// Renders the animated neon grid, parallax starfield, corridor rails,
/// and phase-shifted ambient glow behind gameplay entities.
class NeonBackground extends Component with HasGameReference<NeonPulseGame> {
  NeonBackground() : super(priority: -10);

  final Random _rng = Random(42);
  final List<_Star> _stars = [];
  double _gridOffset = 0;
  double _time = 0;

  @override
  Future<void> onLoad() async {
    _seedStars();
  }

  void _seedStars() {
    _stars.clear();
    for (var i = 0; i < 64; i++) {
      _stars.add(
        _Star(
          xRatio: _rng.nextDouble(),
          y: _rng.nextDouble() * 1200,
          radius: 0.7 + _rng.nextDouble() * 1.9,
          speedFactor: 0.14 + _rng.nextDouble() * 0.52,
          alpha: 0.25 + _rng.nextDouble() * 0.6,
          twinkleOffset: _rng.nextDouble() * pi * 2,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    final speed = game.effectiveBackgroundSpeed;
    const gridSpacing = 56.0;
    _gridOffset = (_gridOffset + speed * dt) % gridSpacing;

    final height = game.size.y > 0 ? game.size.y : 800.0;
    for (final star in _stars) {
      star.y += speed * star.speedFactor * dt;
      if (star.y > height + 8) {
        star.y = -8;
        star.xRatio = _rng.nextDouble();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final size = game.size;
    if (size.x <= 0 || size.y <= 0) return;

    final fullRect = Offset.zero & Size(size.x, size.y);
    final accent = game.currentPhaseAccent;
    final slowActive = game.isSlowMoActive;

    // Deep night gradient backdrop.
    final bgPaint = Paint()
      ..shader = Gradient.linear(
        Offset.zero,
        Offset(0, size.y),
        [
          NeonColors.backgroundTop,
          Color.lerp(NeonColors.backgroundBottom, accent, 0.08)!,
        ],
      );
    canvas.drawRect(fullRect, bgPaint);

    // Subtle ambient glow at the top horizon.
    final horizonPaint = Paint()
      ..shader = Gradient.radial(
        Offset(size.x / 2, size.y * 0.12),
        size.x * 0.9,
        [
          accent.withValues(alpha: slowActive ? 0.18 : 0.12),
          const Color(0x00000000),
        ],
      );
    canvas.drawRect(fullRect, horizonPaint);

    final playLeft = game.playLeft;
    final playRight = game.playRight;
    final playWidth = playRight - playLeft;

    // Outer side dimmers for desktop/tablet screens.
    if (playLeft > 2) {
      final dimmer = Paint()..color = const Color(0x6602030A);
      canvas.drawRect(Rect.fromLTWH(0, 0, playLeft, size.y), dimmer);
      canvas.drawRect(
        Rect.fromLTWH(playRight, 0, size.x - playRight, size.y),
        dimmer,
      );
    }

    // Clip grid inside corridor for crisp arcade framing.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(playLeft, 0, playWidth, size.y));

    // Scrolling subtle vertical lane lines.
    final vLinePaint = Paint()
      ..color = accent.withValues(alpha: 0.075)
      ..strokeWidth = 1.0;
    const verticalColumns = 6;
    for (var i = 1; i < verticalColumns; i++) {
      final x = playLeft + (playWidth / verticalColumns) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.y), vLinePaint);
    }

    // Scrolling horizontal grid lines.
    const gridSpacing = 56.0;
    final hLinePaint = Paint()
      ..color = accent.withValues(alpha: 0.09)
      ..strokeWidth = 1.0;
    for (var y = -gridSpacing + _gridOffset; y < size.y + gridSpacing; y += gridSpacing) {
      canvas.drawLine(Offset(playLeft, y), Offset(playRight, y), hLinePaint);
    }

    // Speed streaks at high speeds.
    final speedNorm =
        ((game.effectiveBackgroundSpeed - GameConfig.baseScrollSpeed) /
                (GameConfig.maxScrollSpeed - GameConfig.baseScrollSpeed))
            .clamp(0.0, 1.0);
    if (game.state == GameState.playing && speedNorm > 0.2) {
      final streakPaint = Paint()
        ..color = accent.withValues(alpha: 0.14 * speedNorm)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final sx = playLeft + ((i * 73 + 19) % 100) / 100 * playWidth;
        final sy = ((_time * (520 + i * 35) + i * 130) % (size.y + 120)) - 60;
        canvas.drawLine(Offset(sx, sy), Offset(sx, sy + 26 + 34 * speedNorm), streakPaint);
      }
    }

    canvas.restore();

    // Twinkling parallax stars across the entire canvas.
    for (final star in _stars) {
      final twinkle = 0.65 + 0.35 * sin(_time * 2.8 + star.twinkleOffset);
      final paint = Paint()
        ..color = NeonColors.textPrimary.withValues(alpha: star.alpha * twinkle);
      canvas.drawCircle(
        Offset(star.xRatio * size.x, star.y),
        star.radius,
        paint,
      );
    }

    // Glowing corridor side rails.
    final railColor = slowActive ? NeonColors.slowMoPurple : accent;
    final railGlow = Paint()
      ..color = railColor.withValues(alpha: 0.28)
      ..strokeWidth = 7.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final railCore = Paint()
      ..color = railColor.withValues(alpha: 0.85)
      ..strokeWidth = 2.0;

    canvas.drawLine(Offset(playLeft, 0), Offset(playLeft, size.y), railGlow);
    canvas.drawLine(Offset(playRight, 0), Offset(playRight, size.y), railGlow);
    canvas.drawLine(Offset(playLeft, 0), Offset(playLeft, size.y), railCore);
    canvas.drawLine(Offset(playRight, 0), Offset(playRight, size.y), railCore);

    // Subtle slow-motion edge pulse.
    if (slowActive) {
      final pulse = 0.10 + 0.06 * sin(_time * 6.0);
      final vignettePaint = Paint()
        ..shader = Gradient.radial(
          Offset(size.x / 2, size.y / 2),
          size.y * 0.65,
          [
            const Color(0x00000000),
            NeonColors.slowMoPurple.withValues(alpha: pulse),
          ],
        );
      canvas.drawRect(fullRect, vignettePaint);
    }
  }
}
