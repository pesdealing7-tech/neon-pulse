import 'package:material_ui/material_ui.dart';

import '../game/constants.dart';
import '../game/neon_pulse_game.dart';

/// Glassmorphic neon pause dialog overlay.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({super.key, required this.game});

  final NeonPulseGame game;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: const Color(0x99040610),
        child: ValueListenableBuilder<HudSnapshot>(
          valueListenable: game.hud,
          builder: (context, snapshot, _) {
            return Center(
              child: Container(
                width: 300,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: NeonColors.surfaceGlass,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: NeonColors.playerPrimary.withValues(alpha: 0.45),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NeonColors.playerPrimary.withValues(alpha: 0.18),
                      blurRadius: 32,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pause_circle_outline_rounded,
                      color: NeonColors.playerPrimary,
                      size: 46,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'إيقاف مؤقت',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: NeonColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: game.resumeGame,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: NeonColors.playerPrimary,
                          foregroundColor: const Color(0xFF04101C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text(
                          'متابعة',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: game.startGame,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: NeonColors.textPrimary,
                          side: const BorderSide(color: NeonColors.surfaceBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text(
                          'إعادة المحاولة',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: game.toggleSound,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: snapshot.soundEnabled
                              ? NeonColors.playerPrimary
                              : NeonColors.textMuted,
                          side: const BorderSide(color: NeonColors.surfaceBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          snapshot.soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                        ),
                        label: Text(
                          snapshot.soundEnabled ? 'الصوت: مفعّل' : 'الصوت: مكتوم',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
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
    );
  }
}
