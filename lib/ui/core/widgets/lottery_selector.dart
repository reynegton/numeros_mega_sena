import 'package:material_ui/material_ui.dart';

import '../../../domain/models/lottery_game_type.dart';
import '../theme/app_tokens.dart';

/// Compact badge that identifies a lottery modality using its semantic accent.
class LotteryModalityBadge extends StatelessWidget {
  const LotteryModalityBadge({
    super.key,
    required this.gameType,
    this.useFullName = false,
  });

  final LotteryGameType gameType;
  final bool useFullName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final accent = colors.accentFor(gameType);
    final spec = gameType.spec;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.container,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: accent.foreground.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: accent.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              useFullName ? spec.displayName : spec.shortName,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accent.onContainer,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Responsive wrap of [ChoiceChip]s for selecting or filtering lottery modalities.
class LotteryFilterBar extends StatelessWidget {
  const LotteryFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.includeAll = true,
    this.allLabel = 'Todas',
    this.gameTypes = LotteryGameType.values,
    this.useShortNames = false,
  });

  /// Creates a modality selector that requires a concrete [LotteryGameType]
  /// without an "All" option.
  factory LotteryFilterBar.requiredLottery({
    Key? key,
    required LotteryGameType selected,
    required ValueChanged<LotteryGameType> onSelected,
    List<LotteryGameType> gameTypes = LotteryGameType.values,
    bool useShortNames = false,
  }) {
    return LotteryFilterBar(
      key: key,
      selected: selected,
      onSelected: (value) {
        if (value != null) {
          onSelected(value);
        }
      },
      includeAll: false,
      gameTypes: gameTypes,
      useShortNames: useShortNames,
    );
  }

  final LotteryGameType? selected;
  final ValueChanged<LotteryGameType?> onSelected;
  final bool includeAll;
  final String allLabel;
  final List<LotteryGameType> gameTypes;
  final bool useShortNames;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        if (includeAll)
          ChoiceChip(
            label: Text(allLabel),
            selected: selected == null,
            showCheckmark: false,
            backgroundColor: colors.card,
            selectedColor: colors.positiveContainer,
            side: BorderSide(
              color: selected == null
                  ? colors.positive.withValues(alpha: 0.45)
                  : colors.border,
            ),
            labelStyle: TextStyle(
              color: selected == null
                  ? colors.onPositiveContainer
                  : colorScheme.onSurface,
              fontWeight: selected == null ? FontWeight.w600 : FontWeight.w500,
            ),
            onSelected: (_) => onSelected(null),
          ),
        for (final gameType in gameTypes)
          _buildModalityChip(
            colorScheme: colorScheme,
            colors: colors,
            gameType: gameType,
          ),
      ],
    );
  }

  Widget _buildModalityChip({
    required ColorScheme colorScheme,
    required AppColors colors,
    required LotteryGameType gameType,
  }) {
    final accent = colors.accentFor(gameType);
    final spec = gameType.spec;
    final isSelected = selected == gameType;

    return ChoiceChip(
      avatar: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: accent.foreground,
          shape: BoxShape.circle,
        ),
      ),
      label: Text(useShortNames ? spec.shortName : spec.displayName),
      selected: isSelected,
      showCheckmark: false,
      backgroundColor: colors.card,
      selectedColor: accent.container,
      side: BorderSide(
        color: isSelected
            ? accent.foreground.withValues(alpha: 0.45)
            : colors.border,
      ),
      labelStyle: TextStyle(
        color: isSelected ? accent.onContainer : colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      onSelected: (isNowSelected) {
        if (isNowSelected) {
          onSelected(gameType);
        } else {
          onSelected(includeAll ? null : gameType);
        }
      },
    );
  }
}
