import 'dart:math';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';

class TrophiesTab extends StatelessWidget {
  final PlayerProfile profile;
  final void Function(AchievementDef achievement) onClaimAchievement;

  const TrophiesTab({
    super.key,
    required this.profile,
    required this.onClaimAchievement,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
      children: [
        // Career Stats Grid
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF10262E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Career Stats',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatBox(label: 'Games', value: '${profile.totalGames}'),
                  const SizedBox(width: 8),
                  _StatBox(label: 'Berries', value: '${profile.totalFood}'),
                  const SizedBox(width: 8),
                  _StatBox(label: 'Best Combo', value: '${profile.bestCombo}×'),
                  const SizedBox(width: 8),
                  _StatBox(label: 'Top Run', value: '${profile.highestRunScore}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Achievements & Coin Rewards',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        for (final AchievementDef ach in AchievementDef.catalog)
          _AchievementRow(
            achievement: ach,
            progress: profile.progressForAchievement(ach.id),
            claimed: profile.claimedAchievements.contains(ach.id),
            onClaim: () => onClaimAchievement(ach),
          ),
        const SizedBox(height: 14),
        // Game Modes & Power-ups Guide
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF10262E),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Power-Ups & Special Items',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 10),
              _GuideItem(
                color: Color(0xFFFF5252),
                title: 'Red Berry (+10 pts)',
                desc: 'Standard food. Eat quickly in succession to build up to a 4× combo multiplier.',
              ),
              _GuideItem(
                color: Color(0xFFFBBF24),
                title: 'Golden Apple (+35 pts)',
                desc: 'Timed bonus item that grants high score and extra coins before fading.',
              ),
              _GuideItem(
                color: Color(0xFF38BDF8),
                title: 'Frost Gem (Slow-Mo 6s)',
                desc: 'Temporarily slows snake speed for tight maze turns.',
              ),
              _GuideItem(
                color: Color(0xFFC084FC),
                title: '2× Star (Double Points 8s)',
                desc: 'Doubles every score pickup while active.',
              ),
              _GuideItem(
                color: Color(0xFF34D399),
                title: 'Time Orb (+5s in Blitz)',
                desc: 'Appears in Speed Blitz mode to extend your 60-second timer.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF07131A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00E6A0),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  final AchievementDef achievement;
  final int progress;
  final bool claimed;
  final VoidCallback onClaim;

  const _AchievementRow({
    required this.achievement,
    required this.progress,
    required this.claimed,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final int clamped = min(progress, achievement.target);
    final bool ready = progress >= achievement.target && !claimed;
    final double ratio = (clamped / achievement.target).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF10262E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ready
              ? const Color(0xFFFBBF24)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: (claimed
                      ? const Color(0xFF00E6A0)
                      : const Color(0xFFFBBF24))
                  .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              achievement.icon,
              size: 20,
              color: claimed
                  ? const Color(0xFF00E6A0)
                  : const Color(0xFFFBBF24),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  achievement.description,
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 5,
                          backgroundColor: Colors.white12,
                          color: claimed
                              ? const Color(0xFF00E6A0)
                              : const Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$clamped/${achievement.target}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: ready ? onClaim : null,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFBBF24),
              foregroundColor: const Color(0xFF07131A),
              disabledBackgroundColor: Colors.white10,
              disabledForegroundColor:
                  claimed ? const Color(0xFF00E6A0) : Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(74, 38),
            ),
            child: Text(
              claimed ? 'CLAIMED' : '+${achievement.rewardCoins}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  final Color color;
  final String title;
  final String desc;

  const _GuideItem({
    required this.color,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  desc,
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
