import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/constants.dart';
import 'game/neon_pulse_game.dart';
import 'ui/game_over_overlay.dart';
import 'ui/hangar_overlay.dart';
import 'ui/hud_overlay.dart';
import 'ui/menu_overlay.dart';
import 'ui/pause_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: NeonColors.backgroundTop,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const NeonPulseApp());
}

class NeonPulseApp extends StatefulWidget {
  const NeonPulseApp({super.key, this.game});

  /// Optional injected game instance (useful for widget tests).
  final NeonPulseGame? game;

  @override
  State<NeonPulseApp> createState() => _NeonPulseAppState();
}

class _NeonPulseAppState extends State<NeonPulseApp> {
  late final NeonPulseGame _game;

  @override
  void initState() {
    super.initState();
    _game = widget.game ?? NeonPulseGame();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نبض النيون | Neon Pulse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: NeonColors.backgroundTop,
        colorScheme: const ColorScheme.dark(
          primary: NeonColors.playerPrimary,
          secondary: NeonColors.obstacleMagenta,
          surface: NeonColors.backgroundBottom,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        body: GameWidget<NeonPulseGame>(
          game: _game,
          autofocus: true,
          backgroundBuilder: (context) => const ColoredBox(
            color: NeonColors.backgroundTop,
          ),
          overlayBuilderMap: {
            'menu': (context, game) => MenuOverlay(game: game),
            'hangar': (context, game) => HangarOverlay(game: game),
            'hud': (context, game) => HudOverlay(game: game),
            'pause': (context, game) => PauseOverlay(game: game),
            'gameOver': (context, game) => GameOverOverlay(game: game),
          },
          initialActiveOverlays: const ['menu'],
        ),
      ),
    );
  }
}
