import 'dart:math';
import 'package:flutter/material.dart';

enum Direction { up, down, left, right }

enum GameMode {
  campaign,
  classic,
  portal,
  blitz,
}

extension GameModeInfo on GameMode {
  String get title => switch (this) {
        GameMode.campaign => '100 Levels',
        GameMode.classic => 'Classic',
        GameMode.portal => 'Portal',
        GameMode.blitz => 'Speed Blitz',
      };

  String get shortLabel => switch (this) {
        GameMode.campaign => '100 LEVELS',
        GameMode.classic => 'CLASSIC',
        GameMode.portal => 'PORTAL',
        GameMode.blitz => 'BLITZ 60s',
      };

  String get description => switch (this) {
        GameMode.campaign =>
          'Conquer 100 progressive obstacle levels with rising goals and coin rewards.',
        GameMode.classic =>
          'Traditional walled arena with progressive speed and special power-ups.',
        GameMode.portal =>
          'Walls wrap around to the opposite side. Chain combos without borders.',
        GameMode.blitz =>
          '60-second time attack! Grab Time Orbs (+5s) and chain fast combos.',
      };

  IconData get icon => switch (this) {
        GameMode.campaign => Icons.map_rounded,
        GameMode.classic => Icons.grid_on_rounded,
        GameMode.portal => Icons.all_inclusive_rounded,
        GameMode.blitz => Icons.timer_rounded,
      };

  Color get accent => switch (this) {
        GameMode.campaign => const Color(0xFFFBBF24),
        GameMode.classic => const Color(0xFF00E6A0),
        GameMode.portal => const Color(0xFF38BDF8),
        GameMode.blitz => const Color(0xFFFB7185),
      };
}

enum DifficultySpeed {
  easy,
  moderate,
  hard,
}

extension DifficultySpeedInfo on DifficultySpeed {
  String get label => switch (this) {
        DifficultySpeed.easy => 'Easy',
        DifficultySpeed.moderate => 'Moderate',
        DifficultySpeed.hard => 'Hard',
      };

  String get subtitle => switch (this) {
        DifficultySpeed.easy => 'Relaxed pace · 1× pts',
        DifficultySpeed.moderate => 'Balanced arcade · 1.25× pts',
        DifficultySpeed.hard => 'Fast reflex · 1.5× pts',
      };

  int get baseMs => switch (this) {
        DifficultySpeed.easy => 215,
        DifficultySpeed.moderate => 170,
        DifficultySpeed.hard => 130,
      };

  int get minMs => switch (this) {
        DifficultySpeed.easy => 105,
        DifficultySpeed.moderate => 75,
        DifficultySpeed.hard => 55,
      };

  double get scoreMultiplier => switch (this) {
        DifficultySpeed.easy => 1.0,
        DifficultySpeed.moderate => 1.25,
        DifficultySpeed.hard => 1.5,
      };

  Color get color => switch (this) {
        DifficultySpeed.easy => const Color(0xFF00E6A0),
        DifficultySpeed.moderate => const Color(0xFFFBBF24),
        DifficultySpeed.hard => const Color(0xFFFB7185),
      };
}

enum FoodType {
  berry,
  goldenApple,
  frostGem,
  doubleStar,
  timeOrb,
}

extension FoodTypeInfo on FoodType {
  String get label => switch (this) {
        FoodType.berry => 'Berry',
        FoodType.goldenApple => 'Golden Apple',
        FoodType.frostGem => 'Frost Gem',
        FoodType.doubleStar => '2× Star',
        FoodType.timeOrb => 'Time Orb',
      };

  int get basePoints => switch (this) {
        FoodType.berry => 10,
        FoodType.goldenApple => 35,
        FoodType.frostGem => 15,
        FoodType.doubleStar => 15,
        FoodType.timeOrb => 20,
      };

  Color get color => switch (this) {
        FoodType.berry => const Color(0xFFFF5252),
        FoodType.goldenApple => const Color(0xFFFBBF24),
        FoodType.frostGem => const Color(0xFF38BDF8),
        FoodType.doubleStar => const Color(0xFFC084FC),
        FoodType.timeOrb => const Color(0xFF34D399),
      };
}

class SpecialFood {
  final Point<int> position;
  final FoodType type;
  final DateTime expiresAt;

  const SpecialFood({
    required this.position,
    required this.type,
    required this.expiresAt,
  });
}

class FloatingPopup {
  final Point<double> gridPos;
  final String text;
  final Color color;
  final DateTime createdAt;

  const FloatingPopup({
    required this.gridPos,
    required this.text,
    required this.color,
    required this.createdAt,
  });
}

class SnakeSkin {
  final String id;
  final String name;
  final String subtitle;
  final int price;
  final Color headColor;
  final Color bodyColor;
  final bool isPrism;

  const SnakeSkin({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.headColor,
    required this.bodyColor,
    this.isPrism = false,
  });

  static const List<SnakeSkin> catalog = [
    SnakeSkin(
      id: 'emerald',
      name: 'Emerald Classic',
      subtitle: 'Signature neon teal serpent',
      price: 0,
      headColor: Color(0xFF00E6A0),
      bodyColor: Color(0xFF00A878),
    ),
    SnakeSkin(
      id: 'cobalt',
      name: 'Cobalt Cyber',
      subtitle: 'High-contrast electric sky',
      price: 50,
      headColor: Color(0xFF38BDF8),
      bodyColor: Color(0xFF0284C7),
    ),
    SnakeSkin(
      id: 'solar',
      name: 'Solar Viper',
      subtitle: 'Molten gold and amber scales',
      price: 100,
      headColor: Color(0xFFFBBF24),
      bodyColor: Color(0xFFD97706),
    ),
    SnakeSkin(
      id: 'crimson',
      name: 'Crimson Fang',
      subtitle: 'Ruby arcade striker',
      price: 150,
      headColor: Color(0xFFFB7185),
      bodyColor: Color(0xFFE11D48),
    ),
    SnakeSkin(
      id: 'jade_phantom',
      name: 'Jade Phantom',
      subtitle: 'Mint cybernetic armor',
      price: 200,
      headColor: Color(0xFF6EE7B7),
      bodyColor: Color(0xFF059669),
    ),
    SnakeSkin(
      id: 'amethyst',
      name: 'Amethyst Pulse',
      subtitle: 'Ultraviolet neon viper',
      price: 250,
      headColor: Color(0xFFD8B4FE),
      bodyColor: Color(0xFF9333EA),
    ),
    SnakeSkin(
      id: 'gold_sovereign',
      name: 'Gold Sovereign',
      subtitle: 'Royal gilded scales',
      price: 320,
      headColor: Color(0xFFFDE047),
      bodyColor: Color(0xFFCA8A04),
    ),
    SnakeSkin(
      id: 'prism',
      name: 'Prism Spectrum',
      subtitle: 'Chromatic shifting gradient body',
      price: 400,
      headColor: Color(0xFFF472B6),
      bodyColor: Color(0xFFA855F7),
      isPrism: true,
    ),
  ];

  static SnakeSkin byId(String id) {
    return catalog.firstWhere(
      (skin) => skin.id == id,
      orElse: () => catalog.first,
    );
  }
}

class ArenaTheme {
  final String id;
  final String name;
  final String subtitle;
  final int price;
  final Color boardColor;
  final Color borderColor;
  final Color wallColor;

  const ArenaTheme({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.boardColor,
    required this.borderColor,
    required this.wallColor,
  });

  static const List<ArenaTheme> catalog = [
    ArenaTheme(
      id: 'deep_teal',
      name: 'Deep Teal',
      subtitle: 'Classic Snake Master chamber',
      price: 0,
      boardColor: Color(0xFF0D2028),
      borderColor: Color(0xFF00E6A0),
      wallColor: Color(0xFF335C67),
    ),
    ArenaTheme(
      id: 'midnight',
      name: 'Midnight Slate',
      subtitle: 'Cool dark cobalt grid',
      price: 100,
      boardColor: Color(0xFF0F172A),
      borderColor: Color(0xFF38BDF8),
      wallColor: Color(0xFF475569),
    ),
    ArenaTheme(
      id: 'obsidian',
      name: 'Obsidian Forest',
      subtitle: 'Deep emerald jungle floor',
      price: 150,
      boardColor: Color(0xFF091D16),
      borderColor: Color(0xFF34D399),
      wallColor: Color(0xFF2F5E4E),
    ),
    ArenaTheme(
      id: 'amber_vault',
      name: 'Amber Vault',
      subtitle: 'Warm obsidian & bronze walls',
      price: 200,
      boardColor: Color(0xFF1A1510),
      borderColor: Color(0xFFFBBF24),
      wallColor: Color(0xFF785A28),
    ),
  ];

  static ArenaTheme byId(String id) {
    return catalog.firstWhere(
      (theme) => theme.id == id,
      orElse: () => catalog.first,
    );
  }
}

class CampaignStage {
  final int level;
  final String name;
  final String chapterName;
  final String description;
  final int targetFood;
  final int speedBonusMs;
  final int rewardCoins;
  final Set<Point<int>> obstacles;

  const CampaignStage({
    required this.level,
    required this.name,
    required this.chapterName,
    required this.description,
    required this.targetFood,
    required this.speedBonusMs,
    required this.rewardCoins,
    required this.obstacles,
  });

  static const int cols = 18;
  static const int rows = 24;
  static const int totalLevels = 100;

  static Set<Point<int>> _safeFilter(Iterable<Point<int>> points) {
    // Keep outer 1-cell border ring and spawn lane (y=8..12, x=1..10) clear
    // so every level remains 100% reachable without trapping food.
    return points
        .where((p) =>
            p.x >= 1 &&
            p.x < cols - 1 &&
            p.y >= 1 &&
            p.y < rows - 1 &&
            !(p.y >= 8 && p.y <= 12 && p.x >= 1 && p.x <= 10))
        .toSet();
  }

  static final List<CampaignStage> stages = List<CampaignStage>.generate(
    totalLevels,
    (index) => _buildStage(index + 1),
  );

  static CampaignStage _buildStage(int level) {
    final int chapter = (level - 1) ~/ 20;
    final int sub = (level - 1) % 20;
    final Set<Point<int>> walls = {};

    final String chapterName;
    final String title;
    final String desc;

    switch (chapter) {
      case 0: // Levels 1-20: Emerald Meadows
        chapterName = 'Emerald Meadows';
        title = 'Meadow $level';
        if (level <= 3) {
          desc = 'Open arena warm-up. Collect berries and build combos.';
        } else {
          desc = 'Corner and edge bumpers teach clean turn timing.';
          final int arm = min(3, 1 + sub ~/ 6);
          for (int i = 0; i < arm; i++) {
            walls.add(Point(3 + i, 4));
            walls.add(Point(14 - i, 4));
            walls.add(Point(3 + i, 19));
            walls.add(Point(14 - i, 19));
          }
          if (sub >= 8) {
            walls.add(const Point(3, 5));
            walls.add(const Point(14, 5));
            walls.add(const Point(3, 18));
            walls.add(const Point(14, 18));
          }
          if (sub >= 14) {
            walls.add(const Point(8, 5));
            walls.add(const Point(9, 5));
            walls.add(const Point(8, 18));
            walls.add(const Point(9, 18));
          }
        }
      case 1: // Levels 21-40: Twin Pillars
        chapterName = 'Twin Pillars';
        title = 'Pillars $level';
        desc = 'Symmetrical columns divide the central lanes.';
        final int height = 3 + (sub ~/ 6);
        final int xShift = sub % 3;
        for (int i = 0; i < height; i++) {
          walls.add(Point(4 + xShift, 4 + i));
          walls.add(Point(13 - xShift, 4 + i));
          walls.add(Point(4 + xShift, 19 - i));
          walls.add(Point(13 - xShift, 19 - i));
        }
        if (sub >= 10) {
          walls.add(const Point(13, 10));
          walls.add(const Point(13, 11));
        }
      case 2: // Levels 41-60: Crossroad Maze
        chapterName = 'Crossroad Maze';
        title = 'Crossroad $level';
        desc = 'Staggered horizontal gates test lane switching.';
        final int span = 3 + (sub ~/ 7);
        for (int i = 0; i < span; i++) {
          walls.add(Point(3 + i, 6));
          walls.add(Point(14 - i, 6));
          walls.add(Point(3 + i, 17));
          walls.add(Point(14 - i, 17));
        }
        if (sub % 2 == 0) {
          for (int x = 11; x <= 14; x++) {
            walls.add(Point(x, 12));
          }
        } else {
          for (int y = 7; y <= 9; y++) {
            walls.add(Point(12, y));
          }
          for (int y = 14; y <= 16; y++) {
            walls.add(Point(6, y));
          }
        }
      case 3: // Levels 61-80: Fortress Chambers
        chapterName = 'Fortress Chambers';
        title = 'Fortress $level';
        desc = 'Protected citadel walls with narrow entry portals.';
        for (int x = 6; x <= 11; x++) {
          walls.add(Point(x, 6));
          walls.add(Point(x, 17));
        }
        final int sideLen = 2 + (sub ~/ 8);
        for (int i = 1; i <= sideLen; i++) {
          walls.add(Point(6, 6 + i));
          walls.add(Point(11, 6 + i));
          walls.add(Point(6, 17 - i));
          walls.add(Point(11, 17 - i));
        }
        if (sub >= 8) {
          walls.add(const Point(14, 9));
          walls.add(const Point(14, 14));
          walls.add(const Point(3, 15));
        }
        if (sub >= 14) {
          walls.add(const Point(8, 13));
          walls.add(const Point(9, 13));
        }
      default: // Levels 81-100: Master Gauntlet
        chapterName = 'Master Gauntlet';
        title = 'Gauntlet $level';
        desc = 'High-speed multi-barrier gauntlet for Snake Masters.';
        for (int x = 3; x <= 6; x++) {
          walls.add(Point(x, 4));
          walls.add(Point(x, 19));
        }
        for (int x = 11; x <= 14; x++) {
          walls.add(Point(x, 4));
          walls.add(Point(x, 19));
        }
        for (int y = 5; y <= 7; y++) {
          walls.add(Point(3, y));
          walls.add(Point(14, y));
        }
        for (int y = 16; y <= 18; y++) {
          walls.add(Point(3, y));
          walls.add(Point(14, y));
        }
        final int midOffset = sub % 4;
        for (int x = 7; x <= 10; x++) {
          walls.add(Point(x, 14 + (midOffset % 2)));
        }
        walls.add(Point(12 + (sub % 2), 9));
        walls.add(Point(12 + (sub % 2), 11));
        if (sub >= 10) {
          walls.add(const Point(8, 6));
          walls.add(const Point(9, 6));
        }
    }

    // Add deterministic extra scattered pillar blocks for variety across sub-levels
    if (level >= 12 && sub % 3 == 2) {
      walls.add(Point(2 + (level % 3), 15));
      walls.add(Point(15 - (level % 3), 7));
    }

    final int targetFood = 6 + ((level - 1) ~/ 5);
    final int speedBonusMs = min(40, (level - 1) ~/ 3);
    final int rewardCoins = 15 + ((level - 1) ~/ 10) * 5;

    return CampaignStage(
      level: level,
      name: title,
      chapterName: chapterName,
      description: desc,
      targetFood: targetFood,
      speedBonusMs: speedBonusMs,
      rewardCoins: rewardCoins,
      obstacles: _safeFilter(walls),
    );
  }

  static CampaignStage byLevel(int level) {
    final int clamped = level.clamp(1, totalLevels);
    return stages[clamped - 1];
  }
}

class AchievementDef {
  final String id;
  final String title;
  final String description;
  final int target;
  final int rewardCoins;
  final IconData icon;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    required this.rewardCoins,
    required this.icon,
  });

  static const List<AchievementDef> catalog = [
    AchievementDef(
      id: 'first_bite',
      title: 'First Harvest',
      description: 'Eat 15 berries across all games.',
      target: 15,
      rewardCoins: 30,
      icon: Icons.eco_rounded,
    ),
    AchievementDef(
      id: 'food_collector',
      title: 'Hungry Serpent',
      description: 'Eat 100 berries total.',
      target: 100,
      rewardCoins: 60,
      icon: Icons.restaurant_rounded,
    ),
    AchievementDef(
      id: 'combo_3',
      title: 'Combo Striker',
      description: 'Reach a 3× combo multiplier in a run.',
      target: 3,
      rewardCoins: 45,
      icon: Icons.bolt_rounded,
    ),
    AchievementDef(
      id: 'golden_hunter',
      title: 'Gold Rush',
      description: 'Collect 5 special power-ups or Golden Apples.',
      target: 5,
      rewardCoins: 50,
      icon: Icons.auto_awesome_rounded,
    ),
    AchievementDef(
      id: 'century_score',
      title: 'Century Club',
      description: 'Score 150 or more points in any single run.',
      target: 150,
      rewardCoins: 75,
      icon: Icons.military_tech_rounded,
    ),
    AchievementDef(
      id: 'stage_clearer',
      title: 'Level Climber',
      description: 'Complete 10 Campaign levels.',
      target: 10,
      rewardCoins: 100,
      icon: Icons.flag_rounded,
    ),
    AchievementDef(
      id: 'skin_collector',
      title: 'Style Master',
      description: 'Unlock 2 Snake Skins or Arena Themes.',
      target: 2,
      rewardCoins: 75,
      icon: Icons.palette_rounded,
    ),
    AchievementDef(
      id: 'veteran',
      title: 'Arcade Veteran',
      description: 'Play 10 complete games.',
      target: 10,
      rewardCoins: 55,
      icon: Icons.videogame_asset_rounded,
    ),
  ];
}
