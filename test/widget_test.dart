import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:neon_pulse/game/audio_manager.dart';
import 'package:neon_pulse/game/constants.dart';
import 'package:neon_pulse/game/neon_pulse_game.dart';
import 'package:neon_pulse/game/score_store.dart';
import 'package:neon_pulse/main.dart';

class _NoopAudioManager extends AudioManager {
  @override
  Future<void> init() async {}

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ScoreStore persists score, sound, difficulty, and unlocked skin', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ScoreStore();
    await store.load();
    expect(store.bestScore, 0);
    expect(store.soundEnabled, isTrue);
    expect(store.selectedSkin, ShipSkin.pulse);
    expect(store.difficulty, DifficultyMode.normal);

    // Harder unlock costs: Didine=0, Gamarji=250, Raouf=650, Trap King=1200.
    expect(ShipSkin.nova.isUnlocked(200), isFalse);
    expect(ShipSkin.nova.isUnlocked(250), isTrue);
    expect(ShipSkin.phantom.isUnlocked(649), isFalse);
    expect(ShipSkin.viper.isUnlocked(1199), isFalse);

    final firstRecord = await store.recordRun(score: 120, orbsCollected: 260);
    expect(firstRecord, isTrue);
    expect(store.bestScore, 120);
    expect(store.totalOrbs, 260);

    await store.setSoundEnabled(false);
    await store.setDifficulty(DifficultyMode.hard);
    await store.setSelectedSkin(ShipSkin.nova);

    final reloaded = ScoreStore();
    await reloaded.load();
    expect(reloaded.soundEnabled, isFalse);
    expect(reloaded.difficulty, DifficultyMode.hard);
    expect(reloaded.selectedSkin, ShipSkin.nova);
    expect(reloaded.bestScore, 120);
  });

  testWidgets('NeonPulseApp menu supports difficulty, hangar, sound, and play', (tester) async {
    SharedPreferences.setMockInitialValues({
      'neon_pulse_best_score': 250,
      'neon_pulse_total_orbs': 300,
    });
    final game = NeonPulseGame(audio: _NoopAudioManager());

    await tester.pumpWidget(NeonPulseApp(game: game));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('flash'), findsOneWidget);
    expect(find.text('DZ'), findsOneWidget);
    expect(find.text('أعلى نتيجة: 250'), findsOneWidget);

    // Toggle difficulty.
    await tester.tap(find.text('صعب'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.difficulty, DifficultyMode.hard);

    // Toggle sound off.
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.soundEnabled, isFalse);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);

    // Open hangar and equip unlocked Gamarji skin (requires 250 orbs, have 300).
    await tester.tap(find.text('المركبات (ديدين)'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('حظيرة المركبات'), findsOneWidget);

    await tester.tap(find.text('قمارجي'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.selectedSkin, ShipSkin.nova);

    await tester.tap(find.text('إغلاق'));
    await tester.pump(const Duration(milliseconds: 150));

    // Start gameplay and verify pause/resume.
    await tester.tap(find.text('ابدأ اللعب'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.state, GameState.playing);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.state, GameState.paused);
    expect(find.text('إيقاف مؤقت'), findsOneWidget);
    expect(find.text('الصوت: مكتوم'), findsOneWidget);

    await tester.tap(find.text('متابعة'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.state, GameState.playing);
  });
}
