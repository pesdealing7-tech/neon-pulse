import 'dart:ui';

/// Current lifecycle state of the game session.
enum GameState {
  menu,
  playing,
  paused,
  gameOver,
}

/// Selectable difficulty presets affecting speed, gaps, and score multiplier.
enum DifficultyMode {
  easy(
    id: 'easy',
    label: 'سهل',
    speedFactor: 0.84,
    spawnFactor: 1.18,
    gapBonus: 26.0,
    scoreMultiplier: 0.85,
    accent: Color(0xFF00FFA3),
  ),
  normal(
    id: 'normal',
    label: 'متوازن',
    speedFactor: 1.0,
    spawnFactor: 1.0,
    gapBonus: 0.0,
    scoreMultiplier: 1.0,
    accent: Color(0xFF00F5FF),
  ),
  hard(
    id: 'hard',
    label: 'صعب',
    speedFactor: 1.22,
    spawnFactor: 0.84,
    gapBonus: -16.0,
    scoreMultiplier: 1.35,
    accent: Color(0xFFFF2A85),
  );

  const DifficultyMode({
    required this.id,
    required this.label,
    required this.speedFactor,
    required this.spawnFactor,
    required this.gapBonus,
    required this.scoreMultiplier,
    required this.accent,
  });

  final String id;
  final String label;
  final double speedFactor;
  final double spawnFactor;
  final double gapBonus;
  final double scoreMultiplier;
  final Color accent;

  static DifficultyMode fromId(String? id) {
    for (final mode in values) {
      if (mode.id == id) return mode;
    }
    return DifficultyMode.normal;
  }
}

/// Unlockable character vehicles with glowing neon auras and portraits.
enum ShipSkin {
  pulse(
    id: 'pulse',
    name: 'ديدين',
    assetFile: 'didine.png',
    requiredOrbs: 0,
    primary: Color(0xFF00F5FF),
    accent: Color(0xFF00A6FF),
    hull: Color(0xFF061B2E),
  ),
  nova(
    id: 'nova',
    name: 'قمارجي',
    assetFile: 'gamarji.png',
    requiredOrbs: 250,
    primary: Color(0xFFFFD166),
    accent: Color(0xFFFF9F1C),
    hull: Color(0xFF281A05),
  ),
  phantom(
    id: 'phantom',
    name: 'رؤوف',
    assetFile: 'raouf.png',
    requiredOrbs: 650,
    primary: Color(0xFFC084FC),
    accent: Color(0xFFFF2A85),
    hull: Color(0xFF1D0B2B),
  ),
  viper(
    id: 'viper',
    name: 'طراب كينغ',
    assetFile: 'trapking.png',
    requiredOrbs: 1200,
    primary: Color(0xFF00FFA3),
    accent: Color(0xFF00C2FF),
    hull: Color(0xFF05241A),
  );

  const ShipSkin({
    required this.id,
    required this.name,
    required this.assetFile,
    required this.requiredOrbs,
    required this.primary,
    required this.accent,
    required this.hull,
  });

  final String id;
  final String name;
  final String assetFile;
  final int requiredOrbs;
  final Color primary;
  final Color accent;
  final Color hull;

  String get assetPath => 'assets/images/ships/$assetFile';
  String get flameImageKey => 'ships/$assetFile';

  bool isUnlocked(int totalOrbs) => totalOrbs >= requiredOrbs;

  static ShipSkin fromId(String? id) {
    for (final skin in values) {
      if (skin.id == id) return skin;
    }
    return ShipSkin.pulse;
  }
}

/// Visual & gameplay neon palette for Neon Pulse.
abstract final class NeonColors {
  static const Color backgroundTop = Color(0xFF050612);
  static const Color backgroundBottom = Color(0xFF0C1030);

  static const Color rail = Color(0xFF00F5FF);
  static const Color grid = Color(0xFF28356D);

  static const Color playerCore = Color(0xFFFFFFFF);
  static const Color playerPrimary = Color(0xFF00F5FF);
  static const Color playerAccent = Color(0xFF00A6FF);

  static const Color obstacleMagenta = Color(0xFFFF2A85);
  static const Color obstacleCoral = Color(0xFFFF5E3A);
  static const Color obstacleViolet = Color(0xFFC026D3);

  static const Color orbGold = Color(0xFFFFD166);
  static const Color shieldEmerald = Color(0xFF00FFA3);
  static const Color slowMoPurple = Color(0xFFA855F7);

  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color surfaceGlass = Color(0xCC0B1026);
  static const Color surfaceBorder = Color(0x4400F5FF);

  /// Subtle background accent colors cycling as the player advances levels.
  static const List<Color> phaseAccents = [
    Color(0xFF00F5FF), // Level 1: Cyan
    Color(0xFF8B5CF6), // Level 2: Violet
    Color(0xFFFF2A85), // Level 3: Magenta
    Color(0xFF00FFA3), // Level 4: Emerald
    Color(0xFFFF9F1C), // Level 5: Amber
  ];
}

/// Core gameplay tuning constants.
abstract final class GameConfig {
  static const double maxPlayWidth = 460.0;
  static const double playfieldInset = 12.0;

  static const double playerYRatio = 0.80;
  static const double playerVisualSize = 40.0;
  static const double playerHitboxRadius = 12.0;
  static const double playerFollowSpeed = 16.5;
  static const double playerKeyboardSpeed = 430.0;

  static const double baseScrollSpeed = 235.0;
  static const double maxScrollSpeed = 590.0;
  static const double speedRampPerSecond = 6.8;

  static const double baseSpawnInterval = 1.50;
  static const double minSpawnInterval = 0.64;

  static const double slowMoFactor = 0.50;
  static const double slowMoDuration = 5.5;

  static const double comboDuration = 4.5;
  static const int maxComboMultiplier = 5;

  static const int orbBasePoints = 15;
  static const int nearMissBasePoints = 25;
  static const int levelScoreStep = 300;
}
