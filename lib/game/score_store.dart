import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';

/// Persists best score, lifetime orb total, audio preference, skin, and difficulty.
class ScoreStore {
  static const String _bestScoreKey = 'neon_pulse_best_score';
  static const String _totalGamesKey = 'neon_pulse_total_games';
  static const String _totalOrbsKey = 'neon_pulse_total_orbs';
  static const String _soundEnabledKey = 'neon_pulse_sound_enabled';
  static const String _selectedSkinKey = 'neon_pulse_selected_skin';
  static const String _difficultyKey = 'neon_pulse_difficulty';

  int bestScore = 0;
  int totalGames = 0;
  int totalOrbs = 0;
  bool soundEnabled = true;
  ShipSkin selectedSkin = ShipSkin.pulse;
  DifficultyMode difficulty = DifficultyMode.normal;

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    bestScore = _prefs?.getInt(_bestScoreKey) ?? 0;
    totalGames = _prefs?.getInt(_totalGamesKey) ?? 0;
    totalOrbs = _prefs?.getInt(_totalOrbsKey) ?? 0;
    soundEnabled = _prefs?.getBool(_soundEnabledKey) ?? true;
    selectedSkin = ShipSkin.fromId(_prefs?.getString(_selectedSkinKey));
    if (!selectedSkin.isUnlocked(totalOrbs)) {
      selectedSkin = ShipSkin.pulse;
    }
    difficulty = DifficultyMode.fromId(_prefs?.getString(_difficultyKey));
  }

  Future<void> setSoundEnabled(bool value) async {
    soundEnabled = value;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setBool(_soundEnabledKey, value);
  }

  Future<void> setSelectedSkin(ShipSkin skin) async {
    selectedSkin = skin;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_selectedSkinKey, skin.id);
  }

  Future<void> setDifficulty(DifficultyMode mode) async {
    difficulty = mode;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_difficultyKey, mode.id);
  }

  /// Saves the end-of-run results and returns true if a new high score was set.
  Future<bool> recordRun({
    required int score,
    required int orbsCollected,
  }) async {
    final isNewBest = score > bestScore;
    if (isNewBest) {
      bestScore = score;
    }
    totalGames += 1;
    totalOrbs += orbsCollected;

    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setInt(_bestScoreKey, bestScore);
    await prefs.setInt(_totalGamesKey, totalGames);
    await prefs.setInt(_totalOrbsKey, totalOrbs);
    return isNewBest;
  }
}
