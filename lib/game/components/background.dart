import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/flame.dart';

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

/// Renders the animated aerial Casbah background moving dynamically with the
/// player's ship (continuous vertical scroll, ship-coupled horizontal parallax,
/// subtle banking tilt, and speed-linked zoom), layered under neon rails and streaks.
class NeonBackground extends Component with HasGameReference<NeonPulseGame> {
  NeonBackground() : super(priority: -10);

  final Random _rng = Random(42);
  final List<_Star> _stars = [];

  Image? _bgImage;
  double _scrollY = 0;
  double _gridOffset = 0;
  double _parallaxX = 0;
  double _bankAngle = 0;
  double _zoom = 1.08;
  double _lastPlayerX = 0;
  double _time = 0;

  @override
  Future<void> onLoad() async {
    _seedStars();
    unawaited(_loadBackgroundImage());
  }

  Future<void> _loadBackgroundImage() async {
    try {
      _bgImage = await Flame.images.load('casbah_bg.jpg');
    } catch (_) {
      // Fallback gracefully to the procedural neon grid if image fails to load.
      _bgImage = null;
    }
  }

  void _seedStars() {
    _stars.clear();
    for (var i = 0; i < 42; i++) {
      _stars.add(
        _Star(
          xRatio: _rng.nextDouble(),
          y: _rng.nextDouble() * 1200,
          radius: 0.7 + _rng.nextDouble() * 1.5,
          speedFactor: 0.25 + _rng.nextDouble() * 0.55,
          alpha: 0.16 + _rng.nextDouble() * 0.4,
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

    // Continuous aerial forward scroll (slightly slower than obstacles for altitude depth).
    _scrollY += speed * 0.62 * dt;

    // Ship-coupled parallax & subtle drone/jet camera bank.
    if (game.size.x > 0 && game.playWidth > 0) {
      final centerX = (game.playLeft + game.playRight) / 2;
      final px = game.player.isMounted ? game.player.position.x : centerX;
      final normOffset = ((px - centerX) / (game.playWidth / 2)).clamp(-1.0, 1.0);
      final targetParallaxX = -normOffset * 42.0;
      final follow = (1 - exp(-7.5 * dt)).clamp(0.0, 1.0);
      _parallaxX += (targetParallaxX - _parallaxX) * follow;

      final vx = dt > 0 ? (px - _lastPlayerX) / dt : 0.0;
      _lastPlayerX = px;
      final targetBank = (-vx / 2600.0).clamp(-0.028, 0.028);
      _bankAngle += (targetBank - _bankAngle) * (1 - exp(-6.0 * dt));
    }

    // Dynamic speed-linked zoom with subtle flight pulse.
    final speedNorm = ((speed - GameConfig.baseScrollSpeed) /
            (GameConfig.maxScrollSpeed - GameConfig.baseScrollSpeed))
        .clamp(0.0, 1.0);
    final pulse = 0.008 * sin(_time * 1.8);
    final targetZoom = 1.12 + speedNorm * 0.08 + pulse;
    _zoom += (targetZoom - _zoom) * (1 - exp(-3.5 * dt));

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

    final img = _bgImage;
    if (img != null) {
      _renderDynamicImageBackground(canvas, size, img, accent, slowActive);
    } else {
      // Procedural fallback gradient while loading or in headless tests.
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
    }

    // Readability atmospheric tint so neon ship, obstacles, and HUD pop cleanly.
    final tintBase = slowActive ? const Color(0xFF130929) : const Color(0xFF060A18);
    final scrimPaint = Paint()
      ..shader = Gradient.linear(
        Offset.zero,
        Offset(0, size.y),
        [
          tintBase.withValues(alpha: slowActive ? 0.62 : 0.56),
          Color.lerp(tintBase, accent, 0.08)!.withValues(alpha: 0.44),
          tintBase.withValues(alpha: 0.60),
        ],
        const [0.0, 0.5, 1.0],
      );
    canvas.drawRect(fullRect, scrimPaint);

    // Subtle edge vignette for depth.
    final vignette = Paint()
      ..shader = Gradient.radial(
        Offset(size.x / 2, size.y * 0.52),
        max(size.x, size.y) * 0.72,
        [
          const Color(0x00000000),
          const Color(0x7803050C),
        ],
      );
    canvas.drawRect(fullRect, vignette);

    final playLeft = game.playLeft;
    final playRight = game.playRight;
    final playWidth = playRight - playLeft;

    // Outer side dimmers for tablet/desktop screens.
    if (playLeft > 2) {
      final dimmer = Paint()..color = const Color(0x6602030A);
      canvas.drawRect(Rect.fromLTWH(0, 0, playLeft, size.y), dimmer);
      canvas.drawRect(
        Rect.fromLTWH(playRight, 0, size.x - playRight, size.y),
        dimmer,
      );
    }

    // Subtle scrolling neon overlay grid & speed streaks inside corridor.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(playLeft, 0, playWidth, size.y));

    final gridAlpha = img != null ? 0.045 : 0.09;
    final hLinePaint = Paint()
      ..color = accent.withValues(alpha: gridAlpha)
      ..strokeWidth = 1.0;
    const gridSpacing = 56.0;
    for (var y = -gridSpacing + _gridOffset; y < size.y + gridSpacing; y += gridSpacing) {
      canvas.drawLine(Offset(playLeft, y), Offset(playRight, y), hLinePaint);
    }

    final speedNorm =
        ((game.effectiveBackgroundSpeed - GameConfig.baseScrollSpeed) /
                (GameConfig.maxScrollSpeed - GameConfig.baseScrollSpeed))
            .clamp(0.0, 1.0);
    if (game.state == GameState.playing) {
      final streakOpacity = 0.08 + 0.16 * speedNorm;
      final streakPaint = Paint()
        ..color = (slowActive ? NeonColors.slowMoPurple : accent)
            .withValues(alpha: streakOpacity)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 10; i++) {
        final sx = playLeft + ((i * 73 + 19) % 100) / 100 * playWidth + _parallaxX * 0.35;
        final sy = ((_time * (480 + i * 40) + i * 140) % (size.y + 120)) - 60;
        canvas.drawLine(
          Offset(sx, sy),
          Offset(sx, sy + 24 + 40 * speedNorm),
          streakPaint,
        );
      }
    }

    canvas.restore();

    // Subtle drifting light dust particles for extra parallax depth.
    for (final star in _stars) {
      final twinkle = 0.65 + 0.35 * sin(_time * 2.8 + star.twinkleOffset);
      final px = (star.xRatio * size.x + _parallaxX * star.speedFactor) % size.x;
      final paint = Paint()
        ..color = NeonColors.textPrimary.withValues(alpha: star.alpha * twinkle);
      canvas.drawCircle(Offset(px, star.y), star.radius, paint);
    }

    // Glowing corridor side rails.
    final railColor = slowActive ? NeonColors.slowMoPurple : accent;
    final railGlow = Paint()
      ..color = railColor.withValues(alpha: 0.30)
      ..strokeWidth = 7.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final railCore = Paint()
      ..color = railColor.withValues(alpha: 0.88)
      ..strokeWidth = 2.0;

    canvas.drawLine(Offset(playLeft, 0), Offset(playLeft, size.y), railGlow);
    canvas.drawLine(Offset(playRight, 0), Offset(playRight, size.y), railGlow);
    canvas.drawLine(Offset(playLeft, 0), Offset(playLeft, size.y), railCore);
    canvas.drawLine(Offset(playRight, 0), Offset(playRight, size.y), railCore);

    if (slowActive) {
      final pulse = 0.12 + 0.06 * sin(_time * 6.0);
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

  void _renderDynamicImageBackground(
    Canvas canvas,
    Vector2 size,
    Image img,
    Color accent,
    bool slowActive,
  ) {
    final imgW = img.width.toDouble();
    final imgH = img.height.toDouble();

    // Scale image to cover viewport width with generous extra margin for parallax & banking.
    final drawW = max(size.x * 1.18, imgW * (size.x / imgW) * 1.18);
    final drawH = drawW * (imgH / imgW);
    final offsetY = _scrollY % drawH;

    final srcRect = Rect.fromLTWH(0, 0, imgW, imgH);
    final filterPaint = Paint()..filterQuality = FilterQuality.medium;

    canvas.save();
    // Apply dynamic zoom + subtle camera bank centered on the screen.
    canvas.translate(size.x / 2 + _parallaxX, size.y / 2);
    canvas.rotate(_bankAngle);
    canvas.scale(_zoom);
    canvas.translate(-size.x / 2, -size.y / 2);

    // Draw enough vertically tiled segments to fill the tilted/zoomed viewport seamlessly.
    final left = (size.x - drawW) / 2;
    var y = -drawH + offsetY;
    while (y < size.y + drawH) {
      final dstRect = Rect.fromLTWH(left, y, drawW, drawH + 1.0);
      canvas.drawImageRect(img, srcRect, dstRect, filterPaint);
      y += drawH;
    }

    canvas.restore();
  }
}
