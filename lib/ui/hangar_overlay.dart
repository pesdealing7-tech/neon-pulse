import 'package:material_ui/material_ui.dart';

import '../game/constants.dart';
import '../game/neon_pulse_game.dart';

/// Neon vehicle hangar modal displaying character portraits and harder orb progress.
class HangarOverlay extends StatelessWidget {
  const HangarOverlay({super.key, required this.game});

  final NeonPulseGame game;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: const Color(0xBB040610),
        child: SafeArea(
          child: ValueListenableBuilder<HudSnapshot>(
            valueListenable: game.hud,
            builder: (context, snapshot, _) {
              return Center(
                child: SingleChildScrollView(
                  child: Container(
                    width: 344,
                    margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: NeonColors.surfaceGlass,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: NeonColors.playerPrimary.withValues(alpha: 0.5),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: NeonColors.playerPrimary.withValues(alpha: 0.2),
                          blurRadius: 34,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.rocket_launch_rounded,
                              color: NeonColors.playerPrimary,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'حظيرة المركبات',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: NeonColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: NeonColors.orbGold.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: NeonColors.orbGold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.toll_rounded,
                                    size: 14,
                                    color: NeonColors.orbGold,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${snapshot.totalOrbs}',
                                    style: const TextStyle(
                                      color: NeonColors.orbGold,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.78,
                          children: ShipSkin.values.map((skin) {
                            final unlocked = skin.isUnlocked(snapshot.totalOrbs);
                            final selected = snapshot.selectedSkin == skin;
                            final progress = skin.requiredOrbs > 0
                                ? (snapshot.totalOrbs / skin.requiredOrbs).clamp(0.0, 1.0)
                                : 1.0;
                            return _SkinCard(
                              skin: skin,
                              unlocked: unlocked,
                              selected: selected,
                              progress: progress,
                              onTap: unlocked ? () => game.selectSkin(skin) : null,
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton(
                            onPressed: game.closeHangar,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: NeonColors.textPrimary,
                              side: const BorderSide(color: NeonColors.surfaceBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'إغلاق',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _SkinCard extends StatelessWidget {
  const _SkinCard({
    required this.skin,
    required this.unlocked,
    required this.selected,
    required this.progress,
    required this.onTap,
  });

  final ShipSkin skin;
  final bool unlocked;
  final bool selected;
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected
        ? skin.primary
        : unlocked
            ? skin.primary.withValues(alpha: 0.35)
            : const Color(0x33FFFFFF);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? skin.primary.withValues(alpha: 0.14)
                : const Color(0x66060918),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: selected ? 2.0 : 1.1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : unlocked
                          ? Icons.circle_outlined
                          : Icons.lock_rounded,
                  size: 18,
                  color: selected
                      ? skin.primary
                      : unlocked
                          ? NeonColors.textMuted
                          : NeonColors.orbGold.withValues(alpha: 0.78),
                ),
              ),
              Expanded(
                child: Center(
                  child: Opacity(
                    opacity: unlocked ? 1.0 : 0.72,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: skin.primary.withValues(alpha: unlocked ? 0.36 : 0.16),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        skin.assetPath,
                        width: 68,
                        height: 68,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Text(
                    skin.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: unlocked ? NeonColors.textPrimary : NeonColors.textMuted,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    unlocked
                        ? (selected ? 'مُختارة' : 'جاهزة')
                        : '${skin.requiredOrbs} كرة طاقة',
                    style: TextStyle(
                      color: unlocked
                          ? (selected ? skin.primary : NeonColors.textMuted)
                          : NeonColors.orbGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (!unlocked) ...[
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        height: 4,
                        width: double.infinity,
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: const Color(0x28FFFFFF),
                          valueColor: AlwaysStoppedAnimation(skin.primary.withValues(alpha: 0.8)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
