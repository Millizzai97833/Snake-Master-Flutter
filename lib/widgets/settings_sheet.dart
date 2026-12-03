import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';

class SettingsSheet extends StatelessWidget {
  final PlayerProfile profile;
  final void Function(DifficultySpeed speed) onChangeDifficulty;
  final void Function(bool showDpad) onToggleDpad;
  final void Function(bool enabled) onToggleHaptics;
  final VoidCallback onOpenSponsor;
  final VoidCallback onOpenPrivacy;

  const SettingsSheet({
    super.key,
    required this.profile,
    required this.onChangeDifficulty,
    required this.onToggleDpad,
    required this.onToggleHaptics,
    required this.onOpenSponsor,
    required this.onOpenPrivacy,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Game Settings',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00E6A0),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Difficulty Level',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              profile.difficulty.subtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: profile.difficulty.color,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<DifficultySpeed>(
                segments: [
                  for (final DifficultySpeed speed in DifficultySpeed.values)
                    ButtonSegment<DifficultySpeed>(
                      value: speed,
                      label: Text(speed.label),
                    ),
                ],
                selected: {profile.difficulty},
                onSelectionChanged: (Set<DifficultySpeed> selection) {
                  if (selection.isNotEmpty) {
                    onChangeDifficulty(selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('On-Screen D-Pad'),
              subtitle: const Text(
                'Turn off for swipe-only controls and a larger board',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
              value: profile.showDpad,
              onChanged: onToggleDpad,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Haptic Feedback'),
              subtitle: const Text(
                'Tactile vibration on pickups, combos, and collisions',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
              value: profile.hapticsEnabled,
              onChanged: onToggleHaptics,
            ),
            const Divider(color: Colors.white12, height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onOpenSponsor,
                    icon: const Icon(Icons.open_in_browser, size: 18),
                    label: const Text('VISIT SPONSOR'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onOpenPrivacy,
                    icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                    label: const Text('PRIVACY'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
