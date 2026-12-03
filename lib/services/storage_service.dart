import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_models.dart';

class PlayerProfile {
  final int coins;
  final Map<GameMode, int> bestScores;
  final int unlockedLevel;
  final Set<int> completedLevels;
  final Set<String> unlockedSkins;
  final String selectedSkinId;
  final Set<String> unlockedThemes;
  final String selectedThemeId;
  final Set<String> claimedAchievements;
  final int totalGames;
  final int totalFood;
  final int totalSpecials;
  final int bestCombo;
  final int highestRunScore;
  final DifficultySpeed difficulty;
  final bool showDpad;
  final bool hapticsEnabled;

  const PlayerProfile({
    this.coins = 50,
    this.bestScores = const {
      GameMode.classic: 0,
      GameMode.campaign: 0,
      GameMode.portal: 0,
      GameMode.blitz: 0,
    },
    this.unlockedLevel = 1,
    this.completedLevels = const {},
    this.unlockedSkins = const {'emerald'},
    this.selectedSkinId = 'emerald',
    this.unlockedThemes = const {'deep_teal'},
    this.selectedThemeId = 'deep_teal',
    this.claimedAchievements = const {},
    this.totalGames = 0,
    this.totalFood = 0,
    this.totalSpecials = 0,
    this.bestCombo = 1,
    this.highestRunScore = 0,
    this.difficulty = DifficultySpeed.moderate,
    this.showDpad = true,
    this.hapticsEnabled = true,
  });

  PlayerProfile copyWith({
    int? coins,
    Map<GameMode, int>? bestScores,
    int? unlockedLevel,
    Set<int>? completedLevels,
    Set<String>? unlockedSkins,
    String? selectedSkinId,
    Set<String>? unlockedThemes,
    String? selectedThemeId,
    Set<String>? claimedAchievements,
    int? totalGames,
    int? totalFood,
    int? totalSpecials,
    int? bestCombo,
    int? highestRunScore,
    DifficultySpeed? difficulty,
    bool? showDpad,
    bool? hapticsEnabled,
  }) {
    return PlayerProfile(
      coins: coins ?? this.coins,
      bestScores: bestScores ?? this.bestScores,
      unlockedLevel: unlockedLevel ?? this.unlockedLevel,
      completedLevels: completedLevels ?? this.completedLevels,
      unlockedSkins: unlockedSkins ?? this.unlockedSkins,
      selectedSkinId: selectedSkinId ?? this.selectedSkinId,
      unlockedThemes: unlockedThemes ?? this.unlockedThemes,
      selectedThemeId: selectedThemeId ?? this.selectedThemeId,
      claimedAchievements: claimedAchievements ?? this.claimedAchievements,
      totalGames: totalGames ?? this.totalGames,
      totalFood: totalFood ?? this.totalFood,
      totalSpecials: totalSpecials ?? this.totalSpecials,
      bestCombo: bestCombo ?? this.bestCombo,
      highestRunScore: highestRunScore ?? this.highestRunScore,
      difficulty: difficulty ?? this.difficulty,
      showDpad: showDpad ?? this.showDpad,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  int progressForAchievement(String id) {
    return switch (id) {
      'first_bite' => totalFood,
      'food_collector' => totalFood,
      'combo_3' => bestCombo,
      'golden_hunter' => totalSpecials,
      'century_score' => highestRunScore,
      'stage_clearer' => completedLevels.length,
      'skin_collector' =>
        (unlockedSkins.length - 1) + (unlockedThemes.length - 1),
      'veteran' => totalGames,
      _ => 0,
    };
  }
}

class StorageService {
  static const String _kCoins = 'sm_coins';
  static const String _kBestPrefix = 'sm_best_';
  static const String _kUnlockedLevel = 'sm_unlocked_level';
  static const String _kCompletedLevels = 'sm_completed_levels';
  static const String _kUnlockedSkins = 'sm_unlocked_skins';
  static const String _kSelectedSkin = 'sm_selected_skin';
  static const String _kUnlockedThemes = 'sm_unlocked_themes';
  static const String _kSelectedTheme = 'sm_selected_theme';
  static const String _kClaimedAch = 'sm_claimed_achievements';
  static const String _kTotalGames = 'sm_total_games';
  static const String _kTotalFood = 'sm_total_food';
  static const String _kTotalSpecials = 'sm_total_specials';
  static const String _kBestCombo = 'sm_best_combo';
  static const String _kHighestRun = 'sm_highest_run';
  static const String _kDifficulty = 'sm_difficulty';
  static const String _kShowDpad = 'sm_show_dpad';
  static const String _kHaptics = 'sm_haptics';

  static Future<PlayerProfile> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final Map<GameMode, int> bestScores = {};
      for (final mode in GameMode.values) {
        bestScores[mode] = prefs.getInt('$_kBestPrefix${mode.name}') ?? 0;
      }

      final completedRaw = prefs.getStringList(_kCompletedLevels) ?? [];
      final completed = completedRaw
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

      final skins = (prefs.getStringList(_kUnlockedSkins) ?? ['emerald']).toSet();
      skins.add('emerald');

      final themes =
          (prefs.getStringList(_kUnlockedThemes) ?? ['deep_teal']).toSet();
      themes.add('deep_teal');

      final diffName = prefs.getString(_kDifficulty);
      final difficulty = switch (diffName) {
        'easy' || 'chill' => DifficultySpeed.easy,
        'hard' || 'turbo' => DifficultySpeed.hard,
        _ => DifficultySpeed.moderate,
      };

      return PlayerProfile(
        coins: prefs.getInt(_kCoins) ?? 50,
        bestScores: bestScores,
        unlockedLevel: prefs.getInt(_kUnlockedLevel) ?? 1,
        completedLevels: completed,
        unlockedSkins: skins,
        selectedSkinId: prefs.getString(_kSelectedSkin) ?? 'emerald',
        unlockedThemes: themes,
        selectedThemeId: prefs.getString(_kSelectedTheme) ?? 'deep_teal',
        claimedAchievements:
            (prefs.getStringList(_kClaimedAch) ?? []).toSet(),
        totalGames: prefs.getInt(_kTotalGames) ?? 0,
        totalFood: prefs.getInt(_kTotalFood) ?? 0,
        totalSpecials: prefs.getInt(_kTotalSpecials) ?? 0,
        bestCombo: prefs.getInt(_kBestCombo) ?? 1,
        highestRunScore: prefs.getInt(_kHighestRun) ?? 0,
        difficulty: difficulty,
        showDpad: prefs.getBool(_kShowDpad) ?? true,
        hapticsEnabled: prefs.getBool(_kHaptics) ?? true,
      );
    } catch (_) {
      return const PlayerProfile();
    }
  }

  static Future<void> save(PlayerProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kCoins, profile.coins);
      for (final entry in profile.bestScores.entries) {
        await prefs.setInt('$_kBestPrefix${entry.key.name}', entry.value);
      }
      await prefs.setInt(_kUnlockedLevel, profile.unlockedLevel);
      await prefs.setStringList(
        _kCompletedLevels,
        profile.completedLevels.map((e) => '$e').toList(),
      );
      await prefs.setStringList(
        _kUnlockedSkins,
        profile.unlockedSkins.toList(),
      );
      await prefs.setString(_kSelectedSkin, profile.selectedSkinId);
      await prefs.setStringList(
        _kUnlockedThemes,
        profile.unlockedThemes.toList(),
      );
      await prefs.setString(_kSelectedTheme, profile.selectedThemeId);
      await prefs.setStringList(
        _kClaimedAch,
        profile.claimedAchievements.toList(),
      );
      await prefs.setInt(_kTotalGames, profile.totalGames);
      await prefs.setInt(_kTotalFood, profile.totalFood);
      await prefs.setInt(_kTotalSpecials, profile.totalSpecials);
      await prefs.setInt(_kBestCombo, profile.bestCombo);
      await prefs.setInt(_kHighestRun, profile.highestRunScore);
      await prefs.setString(_kDifficulty, profile.difficulty.name);
      await prefs.setBool(_kShowDpad, profile.showDpad);
      await prefs.setBool(_kHaptics, profile.hapticsEnabled);
    } catch (_) {
      // Ignore storage errors in constrained environments
    }
  }
}
