import 'package:material_ui/material_ui.dart';

import '../game/constants.dart';
import '../game/neon_pulse_game.dart';

/// Minimal, high-contrast HUD shown during active gameplay.
class HudOverlay extends StatelessWidget {
  const HudOverlay({super.key, required this.game});

  final NeonPulseGame game;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ValueListenableBuilder<HudSnapshot>(
          valueListenable: game.hud,
          builder: (context, snapshot, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Score & level block.
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${snapshot.score}',
                              style: TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                color: NeonColors.textPrimary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                shadows: [
                                  Shadow(
                                    color: NeonColors.playerPrimary.withValues(alpha: 0.7),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                _MiniBadge(
                                  text: 'مستوى ${snapshot.level}',
                                  color: NeonColors.playerPrimary,
                                ),
                                if (snapshot.combo > 1) ...[
                                  const SizedBox(width: 8),
                                  _MiniBadge(
                                    text: '×${snapshot.combo}',
                                    color: NeonColors.orbGold,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Active status badges & pause button.
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (snapshot.hasShield)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: NeonColors.shieldEmerald.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: NeonColors.shieldEmerald.withValues(alpha: 0.7),
                                ),
                              ),
                              child: const Icon(
                                Icons.shield_rounded,
                                color: NeonColors.shieldEmerald,
                                size: 20,
                              ),
                            ),
                          IconButton(
                            onPressed: game.pauseGame,
                            tooltip: 'إيقاف مؤقت',
                            style: IconButton.styleFrom(
                              backgroundColor: NeonColors.surfaceGlass,
                              side: const BorderSide(color: NeonColors.surfaceBorder),
                            ),
                            icon: const Icon(
                              Icons.pause_rounded,
                              color: NeonColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Thin combo decay indicator bar.
                  if (snapshot.combo > 1 && snapshot.comboRatio > 0) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: 112,
                        height: 4,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: snapshot.comboRatio,
                            backgroundColor: const Color(0x33FFFFFF),
                            valueColor: const AlwaysStoppedAnimation(NeonColors.orbGold),
                          ),
                        ),
                      ),
                    ),
                  ],

                  // Thin slow-motion timer bar.
                  if (snapshot.slowMoRatio > 0) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: 140,
                        height: 5,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: snapshot.slowMoRatio,
                            backgroundColor: const Color(0x33A855F7),
                            valueColor: const AlwaysStoppedAnimation(
                              NeonColors.slowMoPurple,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
