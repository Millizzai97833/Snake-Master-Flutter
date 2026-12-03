import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/storage_service.dart';

class CustomizeTab extends StatelessWidget {
  final PlayerProfile profile;
  final void Function(SnakeSkin skin) onSelectOrUnlockSkin;
  final void Function(ArenaTheme theme) onSelectOrUnlockTheme;
  final VoidCallback onWatchCoinsAd;
  final bool bonusAdReady;
  final bool bonusAdLoading;
  final String bonusAdMessage;

  const CustomizeTab({
    super.key,
    required this.profile,
    required this.onSelectOrUnlockSkin,
    required this.onSelectOrUnlockTheme,
    required this.onWatchCoinsAd,
    required this.bonusAdReady,
    required this.bonusAdLoading,
    required this.bonusAdMessage,
  });

  @override
  Widget build(BuildContext context) {
    final SnakeSkin activeSkin = SnakeSkin.byId(profile.selectedSkinId);
    final ArenaTheme activeTheme = ArenaTheme.byId(profile.selectedThemeId);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      children: [
        // Live Loadout Preview Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: activeTheme.boardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: activeTheme.borderColor, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ACTIVE LOADOUT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                        color: Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${activeSkin.name} · ${activeTheme.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _SnakeSwatchRow(skin: activeSkin),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF10262E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'COINS',
                      style: TextStyle(fontSize: 9, color: Colors.white54),
                    ),
                    Text(
                      '${profile.coins}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFBBF24),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Unlimited +50 Coins Rewarded Ad Banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF10262E),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFFBBF24).withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFBBF24).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.ondemand_video_rounded,
                  color: Color(0xFFFBBF24),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Watch Video for +50 Coins',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      bonusAdReady
                          ? 'Unlimited · +50 coins after every video'
                          : bonusAdMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Colors.white60),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: bonusAdLoading ? null : onWatchCoinsAd,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFBBF24),
                  foregroundColor: const Color(0xFF07131A),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                child: Text(
                  bonusAdReady
                      ? 'WATCH +50'
                      : bonusAdLoading
                          ? 'LOADING'
                          : 'LOAD AD',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Snake Skins',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        for (final SnakeSkin skin in SnakeSkin.catalog)
          _SkinRow(
            skin: skin,
            unlocked: profile.unlockedSkins.contains(skin.id),
            selected: profile.selectedSkinId == skin.id,
            canAfford: profile.coins >= skin.price,
            onTap: () => onSelectOrUnlockSkin(skin),
          ),
        const SizedBox(height: 14),
        const Text(
          'Arena Themes',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        for (final ArenaTheme theme in ArenaTheme.catalog)
          _ThemeRow(
            theme: theme,
            unlocked: profile.unlockedThemes.contains(theme.id),
            selected: profile.selectedThemeId == theme.id,
            canAfford: profile.coins >= theme.price,
            onTap: () => onSelectOrUnlockTheme(theme),
          ),
      ],
    );
  }
}

class _SnakeSwatchRow extends StatelessWidget {
  final SnakeSkin skin;

  const _SnakeSwatchRow({required this.skin});

  static const List<Color> _prism = [
    Color(0xFFF472B6),
    Color(0xFFC084FC),
    Color(0xFF38BDF8),
    Color(0xFF00E6A0),
    Color(0xFFFBBF24),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final Color c = skin.isPrism
            ? _prism[index % _prism.length]
            : (index == 0 ? skin.headColor : skin.bodyColor);
        return Container(
          width: 17,
          height: 17,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(index == 0 ? 6 : 4),
          ),
        );
      }),
    );
  }
}

class _SkinRow extends StatelessWidget {
  final SnakeSkin skin;
  final bool unlocked;
  final bool selected;
  final bool canAfford;
  final VoidCallback onTap;

  const _SkinRow({
    required this.skin,
    required this.unlocked,
    required this.selected,
    required this.canAfford,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF10262E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? const Color(0xFF00E6A0)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          _SnakeSwatchRow(skin: skin),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  skin.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  skin.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: unlocked || canAfford ? onTap : null,
            style: FilledButton.styleFrom(
              backgroundColor: selected
                  ? Colors.white12
                  : const Color(0xFF00E6A0),
              foregroundColor: selected
                  ? const Color(0xFF00E6A0)
                  : const Color(0xFF07131A),
              disabledBackgroundColor: Colors.white10,
              disabledForegroundColor: Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(82, 38),
            ),
            child: Text(
              selected
                  ? 'EQUIPPED'
                  : unlocked
                      ? 'EQUIP'
                      : '${skin.price} COINS',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeRow extends StatelessWidget {
  final ArenaTheme theme;
  final bool unlocked;
  final bool selected;
  final bool canAfford;
  final VoidCallback onTap;

  const _ThemeRow({
    required this.theme,
    required this.unlocked,
    required this.selected,
    required this.canAfford,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF10262E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? const Color(0xFF00E6A0)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: theme.boardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderColor, width: 2),
            ),
            child: Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: theme.wallColor,
                  borderRadius: BorderRadius.circular(3),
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
                  theme.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  theme.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: Colors.white60),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: unlocked || canAfford ? onTap : null,
            style: FilledButton.styleFrom(
              backgroundColor: selected
                  ? Colors.white12
                  : const Color(0xFF00E6A0),
              foregroundColor: selected
                  ? const Color(0xFF00E6A0)
                  : const Color(0xFF07131A),
              disabledBackgroundColor: Colors.white10,
              disabledForegroundColor: Colors.white38,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(82, 38),
            ),
            child: Text(
              selected
                  ? 'EQUIPPED'
                  : unlocked
                      ? 'EQUIP'
                      : '${theme.price} COINS',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
