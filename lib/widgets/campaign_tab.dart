import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';
import 'snake_painter.dart';

class CampaignTab extends StatefulWidget {
  final PlayerProfile profile;
  final int activeLevel;
  final void Function(int level) onPlayStage;

  const CampaignTab({
    super.key,
    required this.profile,
    required this.activeLevel,
    required this.onPlayStage,
  });

  @override
  State<CampaignTab> createState() => _CampaignTabState();
}

class _CampaignTabState extends State<CampaignTab> {
  late int selectedChapter;
  late int previewLevel;

  static const List<String> _chapterRanges = [
    '1–20',
    '21–40',
    '41–60',
    '61–80',
    '81–100',
  ];

  @override
  void initState() {
    super.initState();
    previewLevel = widget.activeLevel.clamp(1, CampaignStage.totalLevels);
    selectedChapter = (previewLevel - 1) ~/ 20;
  }

  @override
  void didUpdateWidget(covariant CampaignTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeLevel != widget.activeLevel) {
      previewLevel = widget.activeLevel.clamp(1, CampaignStage.totalLevels);
      selectedChapter = (previewLevel - 1) ~/ 20;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int clearedCount = widget.profile.completedLevels.length;
    final CampaignStage previewStage = CampaignStage.byLevel(previewLevel);
    final bool previewUnlocked =
        previewStage.level <= widget.profile.unlockedLevel;
    final bool previewCompleted =
        widget.profile.completedLevels.contains(previewStage.level);

    final int startLevel = selectedChapter * 20 + 1;
    final List<CampaignStage> chapterStages = List.generate(
      20,
      (i) => CampaignStage.byLevel(startLevel + i),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      children: [
        // 100-Level Progress Header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10262E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFFBBF24).withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.map_rounded,
                    color: Color(0xFFFBBF24),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '100-Level Campaign',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    '$clearedCount / ${CampaignStage.totalLevels}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFBBF24),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (clearedCount / CampaignStage.totalLevels).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: Colors.white12,
                  color: const Color(0xFF00E6A0),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Selected Stage Preview Card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10262E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF00E6A0).withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 78,
                decoration: BoxDecoration(
                  color: const Color(0xFF07131A),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: previewCompleted
                        ? const Color(0xFF00E6A0)
                        : const Color(0xFFFBBF24),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: CustomPaint(
                    painter: StagePreviewPainter(
                      obstacles: previewStage.obstacles,
                      accent: previewCompleted
                          ? const Color(0xFF00E6A0)
                          : const Color(0xFFFBBF24),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LEVEL ${previewStage.level} · ${previewStage.chapterName.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Color(0xFFFBBF24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      previewStage.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      previewStage.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Goal: ${previewStage.targetFood} berries · Reward: +${previewStage.rewardCoins} coins',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF00E6A0),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: previewUnlocked
                    ? () => widget.onPlayStage(previewStage.level)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00E6A0),
                  foregroundColor: const Color(0xFF07131A),
                  disabledBackgroundColor: Colors.white12,
                  disabledForegroundColor: Colors.white38,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  minimumSize: const Size(66, 44),
                ),
                child: Text(
                  previewUnlocked ? 'PLAY' : 'LOCKED',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Chapter Filter Chips (1-20, 21-40, 41-60, 61-80, 81-100)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_chapterRanges.length, (idx) {
              final bool active = selectedChapter == idx;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(
                    'LVL ${_chapterRanges[idx]}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: active ? const Color(0xFF07131A) : Colors.white70,
                    ),
                  ),
                  selected: active,
                  selectedColor: const Color(0xFFFBBF24),
                  backgroundColor: const Color(0xFF10262E),
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) {
                    setState(() {
                      selectedChapter = idx;
                      previewLevel = idx * 20 + 1;
                    });
                  },
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),

        // 20-Level Grid for Selected Chapter
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: chapterStages.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.08,
          ),
          itemBuilder: (BuildContext context, int index) {
            final CampaignStage stage = chapterStages[index];
            final bool unlocked = stage.level <= widget.profile.unlockedLevel;
            final bool completed =
                widget.profile.completedLevels.contains(stage.level);
            final bool isCurrent = stage.level == widget.activeLevel;
            final bool isPreview = stage.level == previewLevel;

            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() => previewLevel = stage.level);
                if (unlocked && isPreview) {
                  widget.onPlayStage(stage.level);
                }
              },
              onDoubleTap: unlocked ? () => widget.onPlayStage(stage.level) : null,
              child: Container(
                decoration: BoxDecoration(
                  color: completed
                      ? const Color(0xFF00E6A0).withValues(alpha: 0.14)
                      : unlocked
                          ? const Color(0xFF10262E)
                          : const Color(0xFF0B1920),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isPreview
                        ? const Color(0xFF00E6A0)
                        : isCurrent
                            ? const Color(0xFFFBBF24)
                            : completed
                                ? const Color(0xFF00E6A0).withValues(alpha: 0.45)
                                : Colors.white.withValues(alpha: 0.08),
                    width: isPreview ? 1.8 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${stage.level}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: unlocked ? Colors.white : Colors.white30,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (completed)
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFFBBF24),
                      )
                    else if (unlocked)
                      Text(
                        '${stage.targetFood}🍎',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white60,
                        ),
                      )
                    else
                      const Icon(
                        Icons.lock_rounded,
                        size: 13,
                        color: Colors.white24,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
