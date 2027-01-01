import 'package:material_ui/material_ui.dart';

import '../game/constants.dart';
import '../game/neon_pulse_game.dart';

/// Main start menu overlay rendered above the live animated neon canvas.
class MenuOverlay extends StatelessWidget {
  const MenuOverlay({super.key, required this.game});

  final NeonPulseGame game;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: ValueListenableBuilder<HudSnapshot>(
          valueListenable: game.hud,
          builder: (context, snapshot, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 380),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                      // Top row: best score pill + sound toggle.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (snapshot.bestScore > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: NeonColors.surfaceGlass,
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: NeonColors.orbGold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emoji_events_rounded,
                                    color: NeonColors.orbGold,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'أعلى نتيجة: ${snapshot.bestScore}',
                                    style: const TextStyle(
                                      color: NeonColors.orbGold,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            const SizedBox(width: 8),
                          IconButton(
                            onPressed: game.toggleSound,
                            tooltip: snapshot.soundEnabled ? 'كتم الصوت' : 'تشغيل الصوت',
                            style: IconButton.styleFrom(
                              backgroundColor: NeonColors.surfaceGlass,
                              side: const BorderSide(color: NeonColors.surfaceBorder),
                            ),
                            icon: Icon(
                              snapshot.soundEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              color: snapshot.soundEnabled
                                  ? NeonColors.playerPrimary
                                  : NeonColors.textMuted,
                            ),
                          ),
                        ],
                      ),

                      // Hero title block.
                      Column(
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    'flash',
                                    style: TextStyle(
                                      fontSize: 50,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      color: NeonColors.textPrimary,
                                      letterSpacing: 1.0,
                                      shadows: [
                                        Shadow(
                                          color: const Color(0xFF00E676).withValues(alpha: 0.95),
                                          blurRadius: 22,
                                        ),
                                        Shadow(
                                          color: const Color(0xFF00C853).withValues(alpha: 0.55),
                                          blurRadius: 42,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'DZ',
                                    style: TextStyle(
                                      fontSize: 50,
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      color: NeonColors.textPrimary,
                                      letterSpacing: 1.5,
                                      shadows: [
                                        Shadow(
                                          color: const Color(0xFFFF2A4B).withValues(alpha: 0.95),
                                          blurRadius: 22,
                                        ),
                                        Shadow(
                                          color: const Color(0xFFD50000).withValues(alpha: 0.55),
                                          blurRadius: 42,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'تحلّق فوق القصبة • أركيد النيون',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: snapshot.selectedSkin.primary.withValues(alpha: 0.9),
                              shadows: const [
                                Shadow(color: Color(0xCC000000), blurRadius: 8),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'اسحب لتفادي الحواجز، اجمع كرات الطاقة\nوافتح مركبات نيون جديدة!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.55,
                              color: NeonColors.textMuted.withValues(alpha: 0.95),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Difficulty selector pills.
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: NeonColors.surfaceGlass,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: NeonColors.surfaceBorder),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: DifficultyMode.values.map((mode) {
                                final active = snapshot.difficulty == mode;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  child: InkWell(
                                    onTap: () => game.setDifficulty(mode),
                                    borderRadius: BorderRadius.circular(14),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? mode.accent.withValues(alpha: 0.22)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(14),
                                        border: active
                                            ? Border.all(color: mode.accent.withValues(alpha: 0.7))
                                            : null,
                                      ),
                                      child: Text(
                                        mode.label,
                                        style: TextStyle(
                                          color: active ? mode.accent : NeonColors.textMuted,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),

                      // Bottom CTAs & compact legend.
                      Column(
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                gradient: LinearGradient(
                                  colors: [
                                    snapshot.selectedSkin.primary,
                                    snapshot.selectedSkin.accent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: snapshot.selectedSkin.primary.withValues(alpha: 0.45),
                                    blurRadius: 22,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: game.startGame,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  foregroundColor: const Color(0xFF04101C),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                icon: const Icon(Icons.play_arrow_rounded, size: 30),
                                label: const Text(
                                  'ابدأ اللعب',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: game.openHangar,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: NeonColors.textPrimary,
                                backgroundColor: NeonColors.surfaceGlass,
                                side: BorderSide(
                                  color: snapshot.selectedSkin.primary.withValues(alpha: 0.45),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                              icon: const Icon(Icons.rocket_launch_rounded, size: 19),
                              label: Text(
                                'المركبات (${snapshot.selectedSkin.name})',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _LegendChip(
                                icon: Icons.toll_rounded,
                                color: NeonColors.orbGold,
                                label: 'طاقة',
                              ),
                              SizedBox(width: 10),
                              _LegendChip(
                                icon: Icons.shield_rounded,
                                color: NeonColors.shieldEmerald,
                                label: 'درع',
                              ),
                              SizedBox(width: 10),
                              _LegendChip(
                                icon: Icons.hourglass_bottom_rounded,
                                color: NeonColors.slowMoPurple,
                                label: 'تباطؤ',
                              ),
                            ],
                          ),
                        ],
                      ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: NeonColors.surfaceGlass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
