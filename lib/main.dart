import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yandex_mobileads/mobile_ads.dart';

import 'models/game_models.dart';
import 'services/storage_service.dart';
import 'widgets/campaign_tab.dart';
import 'widgets/customize_tab.dart';
import 'widgets/settings_sheet.dart';
import 'widgets/snake_painter.dart';
import 'widgets/trophies_tab.dart';

const String bannerId = 'R-M-20409416-2';
const String rewardedId = 'R-M-20409416-1';
const String interstitialId = 'R-M-20409416-3';

const Color green = Color(0xFF00E6A0);
const Color background = Color(0xFF07131A);
const Color panel = Color(0xFF10262E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    try {
      await YandexAds.setLogging(true);
      await YandexAds.initialize();
      debugPrint('YANDEX SDK INITIALIZED');
    } catch (error, stack) {
      debugPrint('YANDEX INITIALIZATION ERROR: $error');
      debugPrint('$stack');
    }
  }

  runApp(const SnakeMasterApp());
}

class SnakeMasterApp extends StatelessWidget {
  const SnakeMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snake Master',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const SnakeGamePage(),
    );
  }
}

enum _RewardIntent { revive, bonusCoins }

class SnakeGamePage extends StatefulWidget {
  const SnakeGamePage({super.key});

  @override
  State<SnakeGamePage> createState() => _SnakeGamePageState();
}

class _SnakeGamePageState extends State<SnakeGamePage> {
  static const int cols = 18;
  static const int rows = 24;

  final Random random = Random();
  final InterstitialAdLoader interstitialLoader = InterstitialAdLoader();
  final RewardedAdLoader rewardedLoader = RewardedAdLoader();

  final Uri sponsorUri = Uri.parse(
    'https://auctionr.org/4/734126bad0bd8538a4233f18e7855d55',
  );
  final Uri privacyUri = Uri.parse(
    'https://millizzai97833.github.io/Snake-Master-Flutter/',
  );

  PlayerProfile profile = const PlayerProfile();

  int currentTab = 0; // 0: Play, 1: Levels (100), 2: Skins, 3: Trophies
  GameMode gameMode = GameMode.campaign;
  int activeCampaignLevel = 1;

  Timer? timer;
  Timer? secondTimer;
  Timer? bannerTimer;

  List<Point<int>> snake = [];
  Point<int> food = const Point(8, 12);
  SpecialFood? specialFood;
  List<FloatingPopup> popups = [];

  Direction direction = Direction.right;
  Direction nextDirection = Direction.right;

  int score = 0;
  int foodEatenThisRun = 0;
  int coinsEarnedThisRun = 0;
  int combo = 1;
  DateTime? lastEatAt;
  DateTime? frostUntil;
  DateTime? doubleScoreUntil;
  DateTime? reviveShieldUntil;
  int blitzSecondsLeft = 60;
  int finishedGames = 0;

  bool started = false;
  bool paused = false;
  bool gameOver = false;
  bool stageCleared = false;

  bool bannerReady = false;
  bool bannerLoading = false;
  bool rewardedLoading = false;
  bool rewardedShowing = false;
  bool interstitialLoading = false;

  String bannerMessage = 'Loading advertisement...';
  String rewardedMessage = 'Rewarded ad not ready';

  BannerAd? bannerAd;
  RewardedAd? rewardedAd;
  InterstitialAd? interstitialAd;

  StreamSubscription? bannerStateSubscription;
  StreamSubscription? bannerEventSubscription;

  @override
  void initState() {
    super.initState();
    _initProfile();
    resetGame();

    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        loadBanner();
        loadRewarded();
        loadInterstitial();
      });
    } else {
      rewardedMessage = 'Watch video ads on Android for +50 coins';
    }
  }

  Future<void> _initProfile() async {
    final loaded = await StorageService.load();
    if (!mounted) return;
    setState(() {
      profile = loaded;
      activeCampaignLevel = loaded.unlockedLevel.clamp(
        1,
        CampaignStage.totalLevels,
      );
    });
  }

  void _updateProfile(PlayerProfile nextProfile) {
    setState(() => profile = nextProfile);
    StorageService.save(nextProfile);
  }

  void _triggerHaptic({bool heavy = false}) {
    if (!profile.hapticsEnabled) return;
    if (heavy) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  // ---------------- BANNER ----------------

  Future<void> loadBanner() async {
    if (kIsWeb || !mounted || bannerLoading) return;

    final int width = MediaQuery.of(context).size.width.round();

    bannerTimer?.cancel();
    await bannerStateSubscription?.cancel();
    await bannerEventSubscription?.cancel();

    bannerAd?.destroy();
    bannerAd = null;

    if (!mounted) return;
    setState(() {
      bannerLoading = true;
      bannerReady = false;
      bannerMessage = 'Requesting Yandex banner...';
    });

    try {
      final BannerAd banner = BannerAd(
        adSize: BannerAdSize.sticky(width: width),
      );

      bannerStateSubscription = banner.loadStateStream.listen((state) {
        if (!mounted) return;

        if (state is BannerAdLoadStateLoaded) {
          bannerTimer?.cancel();
          debugPrint('YANDEX BANNER LOADED');
          setState(() {
            bannerReady = true;
            bannerLoading = false;
            bannerMessage = 'Banner loaded';
          });
        } else if (state is BannerAdLoadStateError) {
          bannerTimer?.cancel();
          final String error = state.error.description;
          debugPrint('YANDEX BANNER ERROR: $error');
          setState(() {
            bannerReady = false;
            bannerLoading = false;
            bannerMessage = 'Banner error: $error';
          });
        }
      });

      bannerEventSubscription = banner.events.listen((event) {
        if (event is BannerAdClickedEvent) {
          debugPrint('YANDEX BANNER CLICKED');
        }
        if (event is BannerAdImpressionEvent) {
          debugPrint('YANDEX BANNER IMPRESSION');
        }
      });

      bannerAd = banner;
      banner.load(const AdRequest(adUnitId: bannerId));

      bannerTimer = Timer(const Duration(seconds: 25), () {
        if (!mounted || bannerReady) return;
        setState(() {
          bannerLoading = false;
          bannerMessage = 'Banner timeout. Tap retry.';
        });
        debugPrint('YANDEX BANNER TIMEOUT');
      });
    } catch (error, stack) {
      debugPrint('YANDEX BANNER EXCEPTION: $error');
      debugPrint('$stack');
      if (mounted) {
        setState(() {
          bannerLoading = false;
          bannerMessage = 'Banner error: $error';
        });
      }
    }
  }

  Widget bannerPlacement() {
    return Container(
      width: double.infinity,
      height: 54,
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(10),
      ),
      child: bannerReady && bannerAd != null
          ? AdWidget(bannerAd: bannerAd!)
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Advertisement',
                  style: TextStyle(color: Colors.white54, fontSize: 10),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Text(
                    bannerMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 9,
                    ),
                  ),
                ),
                if (!bannerLoading && !kIsWeb)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 18),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: loadBanner,
                    child: const Text('RETRY', style: TextStyle(fontSize: 9.5)),
                  ),
              ],
            ),
    );
  }

  // ---------------- REWARDED (UNLIMITED +50 COINS & RESUME) ----------------

  Future<void> loadRewarded() async {
    if (kIsWeb ||
        rewardedLoading ||
        rewardedAd != null ||
        rewardedShowing) {
      return;
    }

    setState(() {
      rewardedLoading = true;
      rewardedMessage = 'Loading rewarded video...';
    });

    debugPrint('YANDEX REWARDED REQUEST');

    try {
      final RewardedAd ad = await rewardedLoader
          .loadAd(adRequest: const AdRequest(adUnitId: rewardedId))
          .timeout(const Duration(seconds: 30));

      if (!mounted) {
        ad.destroy();
        return;
      }

      rewardedAd = ad;
      debugPrint('YANDEX REWARDED LOADED');

      setState(() {
        rewardedLoading = false;
        rewardedMessage = 'Rewarded video ready';
      });
    } on TimeoutException {
      debugPrint('YANDEX REWARDED TIMEOUT');
      if (mounted) {
        setState(() {
          rewardedLoading = false;
          rewardedMessage = 'Request timed out. Tap to retry.';
        });
      }
    } on AdRequestError catch (error) {
      debugPrint('YANDEX REWARDED LOAD ERROR: ${error.description}');
      if (mounted) {
        setState(() {
          rewardedLoading = false;
          rewardedMessage = error.description;
        });
      }
    } catch (error, stack) {
      debugPrint('YANDEX REWARDED EXCEPTION: $error');
      debugPrint('$stack');
      if (mounted) {
        setState(() {
          rewardedLoading = false;
          rewardedMessage = 'Ad error: $error';
        });
      }
    }
  }

  Future<void> watchRewarded(_RewardIntent intent) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Yandex Rewarded Video Ads run on Android APK builds.',
          ),
        ),
      );
      return;
    }

    if (rewardedShowing) return;

    final RewardedAd? ad = rewardedAd;
    if (ad == null) {
      await loadRewarded();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video ad is loading. Please try again in a moment.'),
          ),
        );
      }
      return;
    }

    rewardedAd = null;
    setState(() {
      rewardedShowing = true;
      rewardedMessage = 'Playing rewarded video...';
    });

    bool earned = false;

    ad.setAdEventListener(
      eventListener: RewardedAdEventListener(
        onAdShown: () => debugPrint('REWARDED SHOWN'),
        onAdClicked: () => debugPrint('REWARDED CLICKED'),
        onAdImpression: (data) => debugPrint('REWARDED IMPRESSION: $data'),
        onAdFailedToShow: (error) =>
            debugPrint('REWARDED SHOW ERROR: ${error.description}'),
        onAdDismissed: () => debugPrint('REWARDED DISMISSED'),
        onRewarded: (reward) {
          earned = true;
          debugPrint('REWARD: ${reward.amount} ${reward.type}');
        },
      ),
    );

    try {
      await ad.show();
      final dynamic reward = await ad.waitForDismiss();
      if (reward != null) earned = true;

      if (mounted && earned) {
        if (intent == _RewardIntent.revive && gameOver) {
          revive();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Resumed where you left off with a 2.5s shield!'),
            ),
          );
        } else if (intent == _RewardIntent.bonusCoins) {
          _updateProfile(profile.copyWith(coins: profile.coins + 50));
          _triggerHaptic();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('+50 Coins rewarded! Watch again anytime.'),
            ),
          );
        }
      }
    } catch (error, stack) {
      debugPrint('REWARDED SHOW EXCEPTION: $error');
      debugPrint('$stack');
    } finally {
      ad.destroy();
      if (mounted) {
        setState(() {
          rewardedShowing = false;
          rewardedMessage = 'Preparing next rewarded video...';
        });
        // Immediately preload next rewarded ad (unlimited watches)
        loadRewarded();
      }
    }
  }

  // ---------------- INTERSTITIAL ----------------

  Future<void> loadInterstitial() async {
    if (kIsWeb || interstitialLoading || interstitialAd != null) return;

    interstitialLoading = true;
    debugPrint('YANDEX INTERSTITIAL REQUEST');

    try {
      final InterstitialAd ad = await interstitialLoader
          .loadAd(adRequest: const AdRequest(adUnitId: interstitialId))
          .timeout(const Duration(seconds: 30));

      if (!mounted) {
        ad.destroy();
        return;
      }

      interstitialAd = ad;
      debugPrint('YANDEX INTERSTITIAL LOADED');
    } on TimeoutException {
      debugPrint('YANDEX INTERSTITIAL TIMEOUT');
    } on AdRequestError catch (error) {
      debugPrint('YANDEX INTERSTITIAL ERROR: ${error.description}');
    } catch (error, stack) {
      debugPrint('YANDEX INTERSTITIAL EXCEPTION: $error');
      debugPrint('$stack');
    } finally {
      interstitialLoading = false;
    }
  }

  Future<void> showInterstitial() async {
    if (kIsWeb) return;

    final InterstitialAd? ad = interstitialAd;
    if (ad == null) {
      loadInterstitial();
      return;
    }

    interstitialAd = null;

    ad.setAdEventListener(
      eventListener: InterstitialAdEventListener(
        onAdShown: () => debugPrint('INTERSTITIAL SHOWN'),
        onAdClicked: () => debugPrint('INTERSTITIAL CLICKED'),
        onAdImpression: (data) => debugPrint('INTERSTITIAL IMPRESSION: $data'),
        onAdFailedToShow: (error) =>
            debugPrint('INTERSTITIAL SHOW ERROR: ${error.description}'),
        onAdDismissed: () => debugPrint('INTERSTITIAL DISMISSED'),
      ),
    );

    try {
      await ad.show();
      await ad.waitForDismiss();
    } catch (error, stack) {
      debugPrint('INTERSTITIAL SHOW EXCEPTION: $error');
      debugPrint('$stack');
    } finally {
      ad.destroy();
      if (mounted) loadInterstitial();
    }
  }

  // ---------------- EXTERNAL LINKS ----------------

  Future<void> _launchExternal(Uri uri, String failMessage) async {
    if (started && !paused && !gameOver && !stageCleared) {
      timer?.cancel();
      secondTimer?.cancel();
      setState(() => paused = true);
    }

    try {
      final bool opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failMessage)),
        );
      }
    } catch (error) {
      debugPrint('LAUNCH ERROR: $error');
    }
  }

  // ---------------- GAME LOGIC ----------------

  Set<Point<int>> get _activeObstacles {
    if (gameMode != GameMode.campaign) return const {};
    return CampaignStage.byLevel(activeCampaignLevel).obstacles;
  }

  Point<int> _findFreeCell({Point<int>? avoid}) {
    final Set<Point<int>> obstacles = _activeObstacles;
    for (int attempt = 0; attempt < 350; attempt++) {
      final Point<int> candidate = Point(
        random.nextInt(cols),
        random.nextInt(rows),
      );
      if (!snake.contains(candidate) &&
          !obstacles.contains(candidate) &&
          candidate != avoid &&
          specialFood?.position != candidate) {
        return candidate;
      }
    }
    return const Point(0, 0);
  }

  void _maybeSpawnSpecialFood() {
    if (specialFood != null) return;
    if (foodEatenThisRun == 0 || foodEatenThisRun % 3 != 0) return;

    final List<FoodType> pool = [
      FoodType.goldenApple,
      FoodType.frostGem,
      FoodType.doubleStar,
      if (gameMode == GameMode.blitz) FoodType.timeOrb,
    ];
    final FoodType chosen = pool[random.nextInt(pool.length)];
    final Point<int> pos = _findFreeCell(avoid: food);

    specialFood = SpecialFood(
      position: pos,
      type: chosen,
      expiresAt: DateTime.now().add(const Duration(seconds: 9)),
    );
  }

  void _addPopup(Point<int> cell, String text, Color color) {
    popups.add(
      FloatingPopup(
        gridPos: Point(cell.x.toDouble(), cell.y.toDouble()),
        text: text,
        color: color,
        createdAt: DateTime.now(),
      ),
    );
    popups.removeWhere(
      (p) => DateTime.now().difference(p.createdAt).inMilliseconds > 1000,
    );
  }

  int _currentTickMs() {
    final DifficultySpeed diff = profile.difficulty;
    final int stagePenalty = gameMode == GameMode.campaign
        ? CampaignStage.byLevel(activeCampaignLevel).speedBonusMs
        : 0;
    final int speedRamp = foodEatenThisRun * 3;
    int ms = max(diff.minMs, diff.baseMs - stagePenalty - speedRamp);

    if (frostUntil != null && DateTime.now().isBefore(frostUntil!)) {
      ms = (ms * 1.45).round();
    }
    return ms;
  }

  void resetGame() {
    timer?.cancel();
    secondTimer?.cancel();
    snake = [
      const Point(5, 10),
      const Point(4, 10),
      const Point(3, 10),
    ];
    specialFood = null;
    popups = [];
    food = _findFreeCell();
    direction = Direction.right;
    nextDirection = Direction.right;
    score = 0;
    foodEatenThisRun = 0;
    coinsEarnedThisRun = 0;
    combo = 1;
    lastEatAt = null;
    frostUntil = null;
    doubleScoreUntil = null;
    reviveShieldUntil = null;
    blitzSecondsLeft = 60;
    started = false;
    paused = false;
    gameOver = false;
    stageCleared = false;
    if (mounted) setState(() {});
  }

  void startGame() {
    if (gameOver || stageCleared) {
      resetGame();
    }
    if (started && !paused) return;
    setState(() {
      started = true;
      paused = false;
    });
    _startLoops();
  }

  void _startLoops() {
    timer?.cancel();
    secondTimer?.cancel();

    timer = Timer.periodic(
      Duration(milliseconds: _currentTickMs()),
      (_) => moveSnake(),
    );

    secondTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !started || paused || gameOver || stageCleared) return;

      final DateTime now = DateTime.now();
      bool changed = false;

      if (specialFood != null && now.isAfter(specialFood!.expiresAt)) {
        specialFood = null;
        changed = true;
      }
      if (frostUntil != null && now.isAfter(frostUntil!)) {
        frostUntil = null;
        _restartSpeedTimer();
        changed = true;
      }
      if (doubleScoreUntil != null && now.isAfter(doubleScoreUntil!)) {
        doubleScoreUntil = null;
        changed = true;
      }
      if (reviveShieldUntil != null && now.isAfter(reviveShieldUntil!)) {
        reviveShieldUntil = null;
        changed = true;
      }

      if (gameMode == GameMode.blitz) {
        if (blitzSecondsLeft <= 1) {
          blitzSecondsLeft = 0;
          _finishRun(cleared: false);
          return;
        }
        blitzSecondsLeft--;
        changed = true;
      }

      if (changed) setState(() {});
    });
  }

  void _restartSpeedTimer() {
    if (!started || paused || gameOver || stageCleared) return;
    timer?.cancel();
    timer = Timer.periodic(
      Duration(milliseconds: _currentTickMs()),
      (_) => moveSnake(),
    );
  }

  void togglePause() {
    if (!started || gameOver || stageCleared) return;
    setState(() => paused = !paused);
    timer?.cancel();
    secondTimer?.cancel();
    if (!paused) _startLoops();
  }

  void switchMode(GameMode mode, {int? campaignLevel}) {
    if (campaignLevel != null) {
      activeCampaignLevel = campaignLevel.clamp(1, CampaignStage.totalLevels);
    }
    gameMode = mode;
    currentTab = 0;
    resetGame();
  }

  void changeDirection(Direction newDirection) {
    final bool reverse =
        (direction == Direction.up && newDirection == Direction.down) ||
        (direction == Direction.down && newDirection == Direction.up) ||
        (direction == Direction.left && newDirection == Direction.right) ||
        (direction == Direction.right && newDirection == Direction.left);

    if (!reverse) nextDirection = newDirection;
  }

  void _finishRun({required bool cleared}) {
    timer?.cancel();
    secondTimer?.cancel();
    _triggerHaptic(heavy: true);

    final int prevModeBest = profile.bestScores[gameMode] ?? 0;
    final Map<GameMode, int> updatedBests = Map<GameMode, int>.from(
      profile.bestScores,
    );
    updatedBests[gameMode] = max(prevModeBest, score);

    int bonusCoins = 0;
    int unlockedLvl = profile.unlockedLevel;
    final Set<int> completed = Set<int>.from(profile.completedLevels);

    if (cleared && gameMode == GameMode.campaign) {
      final CampaignStage stage = CampaignStage.byLevel(activeCampaignLevel);
      if (!completed.contains(stage.level)) {
        bonusCoins += stage.rewardCoins;
      } else {
        bonusCoins += (stage.rewardCoins / 2).round();
      }
      completed.add(stage.level);
      if (stage.level >= unlockedLvl &&
          stage.level < CampaignStage.totalLevels) {
        unlockedLvl = stage.level + 1;
      }
    }

    final int totalRunCoins = coinsEarnedThisRun + bonusCoins;
    coinsEarnedThisRun = totalRunCoins;

    _updateProfile(
      profile.copyWith(
        coins: profile.coins + totalRunCoins,
        bestScores: updatedBests,
        unlockedLevel: unlockedLvl,
        completedLevels: completed,
        totalGames: profile.totalGames + 1,
        highestRunScore: max(profile.highestRunScore, score),
      ),
    );

    setState(() {
      started = false;
      paused = false;
      gameOver = !cleared;
      stageCleared = cleared;
      finishedGames++;
    });

    if (!cleared && finishedGames % 3 == 0) {
      showInterstitial();
    }
  }

  bool _isCellBlocked(Point<int> cell, List<Point<int>> body) {
    if (cell.x < 0 || cell.x >= cols || cell.y < 0 || cell.y >= rows) {
      return true;
    }
    if (_activeObstacles.contains(cell)) return true;
    if (body.contains(cell)) return true;
    return false;
  }

  Point<int> _stepFrom(Point<int> head, Direction dir) {
    final Point<int> raw = switch (dir) {
      Direction.up => Point(head.x, head.y - 1),
      Direction.down => Point(head.x, head.y + 1),
      Direction.left => Point(head.x - 1, head.y),
      Direction.right => Point(head.x + 1, head.y),
    };
    if (gameMode == GameMode.portal) {
      return Point((raw.x % cols + cols) % cols, (raw.y % rows + rows) % rows);
    }
    return raw;
  }

  void moveSnake() {
    if (!mounted || paused || gameOver || stageCleared || !started) return;

    final DateTime now = DateTime.now();
    final bool shieldActive =
        reviveShieldUntil != null && now.isBefore(reviveShieldUntil!);

    direction = nextDirection;
    final Point<int> head = snake.first;
    Point<int> next = _stepFrom(head, direction);

    final bool eatingBerry = next == food;
    final bool eatingSpecial =
        specialFood != null && next == specialFood!.position;
    final bool eating = eatingBerry || eatingSpecial;

    final List<Point<int>> body =
        eating ? snake : snake.sublist(0, snake.length - 1);

    final bool hitBoundary = gameMode != GameMode.portal &&
        (next.x < 0 || next.x >= cols || next.y < 0 || next.y >= rows);
    final bool collision = hitBoundary ||
        _activeObstacles.contains(next) ||
        body.contains(next);

    if (collision) {
      if (shieldActive) {
        // While Revive Shield is active, auto-steer onto an open direction if possible
        // or pause movement at the wall without killing the player.
        final List<Direction> candidates = [
          direction,
          Direction.up,
          Direction.right,
          Direction.down,
          Direction.left,
        ];
        Direction? safeDir;
        for (final Direction d in candidates) {
          final bool isRev = (direction == Direction.up && d == Direction.down) ||
              (direction == Direction.down && d == Direction.up) ||
              (direction == Direction.left && d == Direction.right) ||
              (direction == Direction.right && d == Direction.left);
          if (isRev) continue;
          final Point<int> probe = _stepFrom(head, d);
          if (!_isCellBlocked(probe, body)) {
            safeDir = d;
            break;
          }
        }
        if (safeDir != null) {
          direction = safeDir;
          nextDirection = safeDir;
          next = _stepFrom(head, safeDir);
        } else {
          return;
        }
      } else {
        _finishRun(cleared: false);
        return;
      }
    }

    int earnedPoints = 0;
    int earnedCoins = 0;
    int specialIncrement = 0;
    bool speedChanged = false;

    if (eating) {
      _triggerHaptic();

      if (lastEatAt != null && now.difference(lastEatAt!).inMilliseconds <= 3500) {
        combo = min(4, combo + 1);
      } else {
        combo = 1;
      }
      lastEatAt = now;

      final int doubleMult =
          (doubleScoreUntil != null && now.isBefore(doubleScoreUntil!))
              ? 2
              : 1;
      final double diffMult = profile.difficulty.scoreMultiplier;

      if (eatingBerry) {
        foodEatenThisRun++;
        earnedPoints +=
            (FoodType.berry.basePoints * combo * doubleMult * diffMult).round();
        earnedCoins += 1;
        final String label =
            combo > 1 ? '+$earnedPoints ($combo×)' : '+$earnedPoints';
        _addPopup(next, label, const Color(0xFF00E6A0));
      }

      if (eatingSpecial && specialFood != null) {
        final SpecialFood sp = specialFood!;
        specialIncrement = 1;
        final int spPts =
            (sp.type.basePoints * combo * doubleMult * diffMult).round();
        earnedPoints += spPts;

        switch (sp.type) {
          case FoodType.goldenApple:
            earnedCoins += 4;
            _addPopup(next, '+$spPts GOLD!', FoodType.goldenApple.color);
          case FoodType.frostGem:
            earnedCoins += 2;
            frostUntil = now.add(const Duration(seconds: 6));
            speedChanged = true;
            _addPopup(next, 'SLOW-MO!', FoodType.frostGem.color);
          case FoodType.doubleStar:
            earnedCoins += 2;
            doubleScoreUntil = now.add(const Duration(seconds: 8));
            _addPopup(next, '2× SCORE!', FoodType.doubleStar.color);
          case FoodType.timeOrb:
            earnedCoins += 2;
            blitzSecondsLeft += 5;
            _addPopup(next, '+5s TIME!', FoodType.timeOrb.color);
          case FoodType.berry:
            break;
        }
        specialFood = null;
      }
    }

    final int nextScore = score + earnedPoints;
    final int prevBest = profile.bestScores[gameMode] ?? 0;

    setState(() {
      snake.insert(0, next);
      if (eating) {
        score = nextScore;
        coinsEarnedThisRun += earnedCoins;
        if (eatingBerry) {
          food = _findFreeCell();
          _maybeSpawnSpecialFood();
        }
      } else {
        snake.removeLast();
      }
    });

    if (eating) {
      final Map<GameMode, int> nextBests = Map<GameMode, int>.from(
        profile.bestScores,
      );
      if (nextScore > prevBest) {
        nextBests[gameMode] = nextScore;
      }

      _updateProfile(
        profile.copyWith(
          bestScores: nextBests,
          totalFood: profile.totalFood + (eatingBerry ? 1 : 0),
          totalSpecials: profile.totalSpecials + specialIncrement,
          bestCombo: max(profile.bestCombo, combo),
          highestRunScore: max(profile.highestRunScore, nextScore),
        ),
      );

      if (gameMode == GameMode.campaign) {
        final CampaignStage stage = CampaignStage.byLevel(activeCampaignLevel);
        if (foodEatenThisRun >= stage.targetFood) {
          _finishRun(cleared: true);
          return;
        }
      }

      if (speedChanged || eatingBerry) {
        _restartSpeedTimer();
      }
    }
  }

  /// Resumes the run from the EXACT snake position, length, score, and level
  /// where the game ended, picking a safe open direction and granting a 2.5s
  /// protective shield so the player can steer away smoothly.
  void revive() {
    if (!mounted || !gameOver) return;
    timer?.cancel();
    secondTimer?.cancel();

    final Point<int> head = snake.isNotEmpty ? snake.first : const Point(5, 10);
    final List<Point<int>> body =
        snake.length > 1 ? snake.sublist(0, snake.length - 1) : snake;

    Direction chosenDir = direction;
    final List<Direction> candidates = [
      direction,
      Direction.up,
      Direction.right,
      Direction.down,
      Direction.left,
    ];
    for (final Direction d in candidates) {
      final bool isRev = (direction == Direction.up && d == Direction.down) ||
          (direction == Direction.down && d == Direction.up) ||
          (direction == Direction.left && d == Direction.right) ||
          (direction == Direction.right && d == Direction.left);
      if (isRev) continue;
      final Point<int> probe = _stepFrom(head, d);
      if (!_isCellBlocked(probe, body)) {
        chosenDir = d;
        break;
      }
    }

    direction = chosenDir;
    nextDirection = chosenDir;
    reviveShieldUntil = DateTime.now().add(const Duration(milliseconds: 2500));
    _addPopup(head, 'REVIVED!', const Color(0xFF38BDF8));

    if (gameMode == GameMode.blitz && blitzSecondsLeft <= 0) {
      blitzSecondsLeft = 15;
    }

    // Refund run coins that were banked on game over so they aren't double-counted
    // when the run eventually finishes again.
    if (coinsEarnedThisRun > 0 && profile.coins >= coinsEarnedThisRun) {
      _updateProfile(profile.copyWith(coins: profile.coins - coinsEarnedThisRun));
    }

    setState(() {
      gameOver = false;
      started = true;
      paused = false;
    });
    _startLoops();
  }

  void handleSwipe(DragUpdateDetails details) {
    if (details.delta.distance < 2) return;
    if (details.delta.dx.abs() > details.delta.dy.abs()) {
      changeDirection(
        details.delta.dx > 0 ? Direction.right : Direction.left,
      );
    } else {
      changeDirection(
        details.delta.dy > 0 ? Direction.down : Direction.up,
      );
    }
  }

  KeyEventResult handleKeyEvent(FocusNode node, KeyEvent event) {
    if (currentTab != 0) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyW) {
      changeDirection(Direction.up);
    } else if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.keyS) {
      changeDirection(Direction.down);
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA) {
      changeDirection(Direction.left);
    } else if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      changeDirection(Direction.right);
    } else if (key == LogicalKeyboardKey.space) {
      if (!started || paused || gameOver || stageCleared) {
        startGame();
      } else {
        togglePause();
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---------------- CUSTOMIZATION & ACHIEVEMENT HANDLERS ----------------

  void _handleSelectOrUnlockSkin(SnakeSkin skin) {
    if (profile.unlockedSkins.contains(skin.id)) {
      _updateProfile(profile.copyWith(selectedSkinId: skin.id));
      return;
    }
    if (profile.coins < skin.price) return;
    final Set<String> nextSkins = Set<String>.from(profile.unlockedSkins)
      ..add(skin.id);
    _updateProfile(
      profile.copyWith(
        coins: profile.coins - skin.price,
        unlockedSkins: nextSkins,
        selectedSkinId: skin.id,
      ),
    );
  }

  void _handleSelectOrUnlockTheme(ArenaTheme theme) {
    if (profile.unlockedThemes.contains(theme.id)) {
      _updateProfile(profile.copyWith(selectedThemeId: theme.id));
      return;
    }
    if (profile.coins < theme.price) return;
    final Set<String> nextThemes = Set<String>.from(profile.unlockedThemes)
      ..add(theme.id);
    _updateProfile(
      profile.copyWith(
        coins: profile.coins - theme.price,
        unlockedThemes: nextThemes,
        selectedThemeId: theme.id,
      ),
    );
  }

  void _handleClaimAchievement(AchievementDef ach) {
    if (profile.claimedAchievements.contains(ach.id)) return;
    if (profile.progressForAchievement(ach.id) < ach.target) return;

    final Set<String> nextClaimed = Set<String>.from(
      profile.claimedAchievements,
    )..add(ach.id);
    _updateProfile(
      profile.copyWith(
        coins: profile.coins + ach.rewardCoins,
        claimedAchievements: nextClaimed,
      ),
    );
    _triggerHaptic();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${ach.title} claimed! +${ach.rewardCoins} Coins'),
      ),
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0D2028),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return SettingsSheet(
              profile: profile,
              onChangeDifficulty: (DifficultySpeed speed) {
                _updateProfile(profile.copyWith(difficulty: speed));
                _restartSpeedTimer();
                setSheetState(() {});
              },
              onToggleDpad: (bool showDpad) {
                _updateProfile(profile.copyWith(showDpad: showDpad));
                setSheetState(() {});
              },
              onToggleHaptics: (bool enabled) {
                _updateProfile(profile.copyWith(hapticsEnabled: enabled));
                setSheetState(() {});
              },
              onOpenSponsor: () {
                Navigator.of(ctx).pop();
                _launchExternal(sponsorUri, 'Could not open sponsor link.');
              },
              onOpenPrivacy: () {
                Navigator.of(ctx).pop();
                _launchExternal(privacyUri, 'Could not open privacy policy.');
              },
            );
          },
        );
      },
    );
  }

  // ---------------- WIDGETS ----------------

  Widget _dpadBtn(IconData icon, Direction dir) {
    return SizedBox(
      width: 48,
      height: 38,
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: () => changeDirection(dir),
        child: Icon(icon, size: 22),
      ),
    );
  }

  Widget _modeAndDifficultyBar() {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final GameMode mode in GameMode.values)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    avatar: Icon(
                      mode.icon,
                      size: 14,
                      color: gameMode == mode ? background : mode.accent,
                    ),
                    label: Text(
                      mode.shortLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: gameMode == mode ? background : Colors.white70,
                      ),
                    ),
                    selected: gameMode == mode,
                    selectedColor: mode.accent,
                    backgroundColor: panel,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    side: BorderSide(
                      color: gameMode == mode
                          ? mode.accent
                          : Colors.white.withValues(alpha: 0.08),
                    ),
                    onSelected: (_) => switchMode(mode),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final DifficultySpeed diff in DifficultySpeed.values)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: diff == DifficultySpeed.hard ? 0 : 6,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () {
                        _updateProfile(profile.copyWith(difficulty: diff));
                        _restartSpeedTimer();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: profile.difficulty == diff
                              ? diff.color.withValues(alpha: 0.18)
                              : panel,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: profile.difficulty == diff
                                ? diff.color
                                : Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                        child: Text(
                          diff.label.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: profile.difficulty == diff
                                ? diff.color
                                : Colors.white60,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _hudDashboard() {
    final int modeBest = profile.bestScores[gameMode] ?? 0;
    final CampaignStage stage = CampaignStage.byLevel(activeCampaignLevel);
    final double levelProgress = gameMode == GameMode.campaign
        ? (foodEatenThisRun / stage.targetFood).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                if (gameMode == GameMode.campaign)
                  Expanded(
                    flex: 5,
                    child: GestureDetector(
                      onTap: () => setState(() => currentTab = 1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LVL ${stage.level}/100 · ${stage.chapterName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFBBF24),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: levelProgress,
                                    minHeight: 6,
                                    backgroundColor: Colors.white12,
                                    color: const Color(0xFF00E6A0),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '$foodEatenThisRun/${stage.targetFood}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          gameMode == GameMode.blitz
                              ? 'TIME LEFT'
                              : '${gameMode.title.toUpperCase()} LENGTH',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white54,
                          ),
                        ),
                        Text(
                          gameMode == GameMode.blitz
                              ? '${blitzSecondsLeft}s'
                              : '${snake.length}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: gameMode == GameMode.blitz &&
                                    blitzSecondsLeft <= 10
                                ? const Color(0xFFFB7185)
                                : gameMode.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 10),
                _compactMetric('SCORE', '$score', green),
                const SizedBox(width: 12),
                _compactMetric('BEST', '$modeBest', const Color(0xFFFBBF24)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: Colors.white54,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _activePowerUpsRow() {
    final DateTime now = DateTime.now();
    final int frostSec = frostUntil != null && now.isBefore(frostUntil!)
        ? frostUntil!.difference(now).inSeconds + 1
        : 0;
    final int doubleSec =
        doubleScoreUntil != null && now.isBefore(doubleScoreUntil!)
            ? doubleScoreUntil!.difference(now).inSeconds + 1
            : 0;
    final int shieldSec =
        reviveShieldUntil != null && now.isBefore(reviveShieldUntil!)
            ? reviveShieldUntil!.difference(now).inSeconds + 1
            : 0;

    if (frostSec == 0 && doubleSec == 0 && shieldSec == 0 && combo <= 1) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Wrap(
        spacing: 6,
        alignment: WrapAlignment.center,
        children: [
          if (combo > 1)
            _statusChip('$combo× COMBO', const Color(0xFF00E6A0)),
          if (doubleSec > 0)
            _statusChip('2× PTS · ${doubleSec}s', FoodType.doubleStar.color),
          if (frostSec > 0)
            _statusChip('FROST · ${frostSec}s', FoodType.frostGem.color),
          if (shieldSec > 0)
            _statusChip('SHIELD · ${shieldSec}s', const Color(0xFF38BDF8)),
        ],
      ),
    );
  }

  Widget _statusChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget gameOverlay() {
    if (started && !paused && !gameOver && !stageCleared) {
      return const SizedBox.shrink();
    }

    final CampaignStage stage = CampaignStage.byLevel(activeCampaignLevel);
    final bool hasNextStage =
        stageCleared && activeCampaignLevel < CampaignStage.totalLevels;

    final String heading = stageCleared
        ? 'LEVEL ${stage.level} CLEAR!'
        : gameOver
            ? (gameMode == GameMode.blitz && blitzSecondsLeft == 0
                ? "TIME'S UP!"
                : 'GAME OVER')
            : paused
                ? 'PAUSED'
                : gameMode == GameMode.campaign
                    ? 'LEVEL ${stage.level}'
                    : gameMode.title.toUpperCase();

    final String subtitle = stageCleared
        ? 'Score: $score · +$coinsEarnedThisRun coins earned!'
        : gameOver
            ? 'Score: $score · +$coinsEarnedThisRun coins banked'
            : paused
                ? 'Tap Resume to continue'
                : gameMode == GameMode.campaign
                    ? '${stage.name} (${profile.difficulty.label})\nEat ${stage.targetFood} berries to clear!'
                    : '${gameMode.description}\nDifficulty: ${profile.difficulty.label}';

    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 256),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xF9071718),
            border: Border.all(color: gameMode.accent),
            borderRadius: BorderRadius.circular(18),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  heading,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: gameMode.accent,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
                const SizedBox(height: 10),
                if (gameOver) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: rewardedLoading
                          ? null
                          : () => watchRewarded(_RewardIntent.revive),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF38BDF8),
                        foregroundColor: const Color(0xFF07131A),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(Icons.play_circle_fill, size: 18),
                      label: Text(
                        rewardedAd != null || kIsWeb
                            ? 'RESUME HERE (WATCH AD)'
                            : rewardedLoading
                                ? 'LOADING VIDEO...'
                                : 'RETRY VIDEO AD',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: rewardedLoading
                          ? null
                          : () => watchRewarded(_RewardIntent.bonusCoins),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      icon: const Icon(
                        Icons.monetization_on_rounded,
                        size: 17,
                        color: Color(0xFFFBBF24),
                      ),
                      label: const Text(
                        'WATCH AD FOR +50 COINS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rewardedMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 9,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (hasNextStage) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        switchMode(
                          GameMode.campaign,
                          campaignLevel: activeCampaignLevel + 1,
                        );
                        startGame();
                      },
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text('NEXT: LEVEL ${activeCampaignLevel + 1}'),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: startGame,
                    child: Text(
                      stageCleared || gameOver
                          ? 'PLAY AGAIN'
                          : paused
                              ? 'RESUME'
                              : 'START GAME',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPlayControls() {
    final bool isRunning = started && !paused && !gameOver && !stageCleared;

    if (!profile.showDpad) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: isRunning ? togglePause : startGame,
                icon: Icon(isRunning ? Icons.pause : Icons.play_arrow, size: 18),
                label: Text(isRunning ? 'PAUSE' : (paused ? 'RESUME' : 'PLAY')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: resetGame,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('RESTART'),
              ),
            ),
          ],
        ),
      );
    }

    // Modern split control dock: D-pad left, Play/Restart + Quick +50 Coins right
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dpadBtn(Icons.arrow_upward, Direction.up),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _dpadBtn(Icons.arrow_back, Direction.left),
                  const SizedBox(width: 4),
                  _dpadBtn(Icons.arrow_downward, Direction.down),
                  const SizedBox(width: 4),
                  _dpadBtn(Icons.arrow_forward, Direction.right),
                ],
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: isRunning ? togglePause : startGame,
                          icon: Icon(
                            isRunning ? Icons.pause : Icons.play_arrow,
                            size: 17,
                          ),
                          label: Text(
                            isRunning ? 'PAUSE' : (paused ? 'RESUME' : 'PLAY'),
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 38,
                      width: 44,
                      child: FilledButton.tonal(
                        style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: resetGame,
                        child: const Icon(Icons.refresh, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: rewardedLoading
                        ? null
                        : () => watchRewarded(_RewardIntent.bonusCoins),
                    icon: const Icon(
                      Icons.ondemand_video_rounded,
                      size: 16,
                      color: Color(0xFFFBBF24),
                    ),
                    label: const Text(
                      'FREE +50 COINS',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFBBF24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArenaBoard(
    SnakeSkin skin,
    ArenaTheme theme,
    bool shieldActive,
  ) {
    return Center(
      child: AspectRatio(
        aspectRatio: cols / rows,
        child: GestureDetector(
          onPanUpdate: handleSwipe,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: theme.boardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: shieldActive
                    ? const Color(0xFF38BDF8)
                    : gameMode == GameMode.portal
                        ? GameMode.portal.accent
                        : theme.borderColor,
                width: shieldActive ? 2.0 : 1.5,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: SnakePainter(
                    snake: snake,
                    food: food,
                    specialFood: specialFood,
                    obstacles: _activeObstacles,
                    popups: popups,
                    direction: direction,
                    skin: skin,
                    theme: theme,
                    portalMode: gameMode == GameMode.portal,
                    shieldActive: shieldActive,
                    cols: cols,
                    rows: rows,
                  ),
                ),
                gameOverlay(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlayTab() {
    final SnakeSkin skin = SnakeSkin.byId(profile.selectedSkinId);
    final ArenaTheme theme = ArenaTheme.byId(profile.selectedThemeId);
    final bool shieldActive = reviveShieldUntil != null &&
        DateTime.now().isBefore(reviveShieldUntil!);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compactHeight = constraints.maxHeight < 460;

        if (compactHeight) {
          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 2),
                _modeAndDifficultyBar(),
                _hudDashboard(),
                _activePowerUpsRow(),
                SizedBox(
                  height: 300,
                  child: _buildArenaBoard(skin, theme, shieldActive),
                ),
                _buildBottomPlayControls(),
              ],
            ),
          );
        }

        return Column(
          children: [
            const SizedBox(height: 2),
            _modeAndDifficultyBar(),
            _hudDashboard(),
            _activePowerUpsRow(),
            Expanded(
              child: _buildArenaBoard(skin, theme, shieldActive),
            ),
            _buildBottomPlayControls(),
          ],
        );
      },
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 2),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset(
              'assets/icon/app_icon.png',
              width: 30,
              height: 30,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'SNAKE MASTER',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: green,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: rewardedLoading
                ? null
                : () => watchRewarded(_RewardIntent.bonusCoins),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    size: 14,
                    color: Color(0xFFFBBF24),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${profile.coins}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBBF24),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '+50',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        color: background,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            visualDensity: VisualDensity.compact,
            onPressed: _openSettingsSheet,
            icon: const Icon(Icons.settings_rounded, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int claimableCount = AchievementDef.catalog
        .where(
          (a) =>
              !profile.claimedAchievements.contains(a.id) &&
              profile.progressForAchievement(a.id) >= a.target,
        )
        .length;

    return Scaffold(
      body: Focus(
        autofocus: true,
        onKeyEvent: handleKeyEvent,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: IndexedStack(
                  index: currentTab,
                  children: [
                    _buildPlayTab(),
                    CampaignTab(
                      profile: profile,
                      activeLevel: activeCampaignLevel,
                      onPlayStage: (int level) {
                        switchMode(GameMode.campaign, campaignLevel: level);
                        startGame();
                      },
                    ),
                    CustomizeTab(
                      profile: profile,
                      onSelectOrUnlockSkin: _handleSelectOrUnlockSkin,
                      onSelectOrUnlockTheme: _handleSelectOrUnlockTheme,
                      onWatchCoinsAd: () =>
                          watchRewarded(_RewardIntent.bonusCoins),
                      bonusAdReady: rewardedAd != null && !rewardedShowing,
                      bonusAdLoading: rewardedLoading,
                      bonusAdMessage: rewardedMessage,
                    ),
                    TrophiesTab(
                      profile: profile,
                      onClaimAchievement: _handleClaimAchievement,
                    ),
                  ],
                ),
              ),
              NavigationBar(
                height: 52,
                backgroundColor: panel,
                indicatorColor: green.withValues(alpha: 0.2),
                selectedIndex: currentTab,
                onDestinationSelected: (int idx) {
                  if (idx != 0 &&
                      started &&
                      !paused &&
                      !gameOver &&
                      !stageCleared) {
                    togglePause();
                  }
                  setState(() => currentTab = idx);
                },
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.sports_esports_outlined),
                    selectedIcon: Icon(Icons.sports_esports_rounded, color: green),
                    label: 'Play',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.map_outlined),
                    selectedIcon: Icon(Icons.map_rounded, color: green),
                    label: '100 Lvls',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.palette_outlined),
                    selectedIcon: Icon(Icons.palette_rounded, color: green),
                    label: 'Skins',
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: claimableCount > 0,
                      label: Text('$claimableCount'),
                      child: const Icon(Icons.emoji_events_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: claimableCount > 0,
                      label: Text('$claimableCount'),
                      child: const Icon(Icons.emoji_events_rounded, color: green),
                    ),
                    label: 'Trophies',
                  ),
                ],
              ),
              bannerPlacement(),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    secondTimer?.cancel();
    bannerTimer?.cancel();
    bannerStateSubscription?.cancel();
    bannerEventSubscription?.cancel();
    bannerAd?.destroy();
    rewardedAd?.destroy();
    interstitialAd?.destroy();
    super.dispose();
  }
}
