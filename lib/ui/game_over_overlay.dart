import 'package:material_ui/material_ui.dart';

import '../game/constants.dart';
import '../game/neon_pulse_game.dart';

/// End-of-run summary overlay with stats, new-record banner, and instant replay.
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({super.key, required this.game});

  final NeonPulseGame game;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: const Color(0xAA040610),
        child: SafeArea(
          child: ValueListenableBuilder<HudSnapshot>(
            valueListenable: game.hud,
            builder: (context, snapshot, _) {
              return Center(
                child: Container(
                  width: 320,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: NeonColors.surfaceGlass,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: (snapshot.isNewBest
                              ? NeonColors.orbGold
                              : NeonColors.obstacleMagenta)
                          .withValues(alpha: 0.55),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (snapshot.isNewBest
                                ? NeonColors.orbGold
                                : NeonColors.obstacleMagenta)
                            .withValues(alpha: 0.2),
                        blurRadius: 36,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (snapshot.isNewBest)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: NeonColors.orbGold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: NeonColors.orbGold.withValues(alpha: 0.65),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: NeonColors.orbGold,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'رقم قياسي جديد!',
                                style: TextStyle(
                                  color: NeonColors.orbGold,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const Text(
                        'انتهت الجولة',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: NeonColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${snapshot.score}',
                        style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          color: snapshot.isNewBest
                              ? NeonColors.orbGold
                              : NeonColors.playerPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          shadows: [
                            Shadow(
                              color: (snapshot.isNewBest
                                      ? NeonColors.orbGold
                                      : NeonColors.playerPrimary)
                                  .withValues(alpha: 0.7),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'أعلى نتيجة: ${snapshot.bestScore}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: NeonColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Compact stats grid.
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: 'المستوى',
                              value: '${snapshot.level}',
                              color: NeonColors.playerPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              label: 'كرات الطاقة',
                              value: '${snapshot.orbsCollected}',
                              color: NeonColors.orbGold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatTile(
                              label: 'تفادي قريب',
                              value: '${snapshot.nearMisses}',
                              color: NeonColors.shieldEmerald,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: const LinearGradient(
                              colors: [
                                NeonColors.playerPrimary,
                                NeonColors.playerAccent,
                              ],
                            ),
                          ),
                          child: ElevatedButton.icon(
                            onPressed: game.startGame,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: const Color(0xFF04101C),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 24),
                            label: const Text(
                              'العب مجدداً',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: game.returnToMenu,
                        style: TextButton.styleFrom(
                          foregroundColor: NeonColors.textMuted,
                        ),
                        icon: const Icon(Icons.home_rounded, size: 18),
                        label: const Text('القائمة الرئيسية'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: NeonColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
