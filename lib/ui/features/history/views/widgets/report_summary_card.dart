import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/lottery_selector.dart';

enum _StatTone { neutral, positive, warning }

/// Card de resumo da conferência histórica offline.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({super.key, required this.report});

  final HistoricalCheckReport report;

  static String _pluralizeTierLabel(PrizeTierSpec tier) {
    if (tier.label.contains(' ')) return tier.label;
    return '${tier.label}s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final spec = report.gameType.spec;
    final hasBestWin = report.winningMatches.isNotEmpty;

    final tiles = <Widget>[
      for (final tier in spec.prizeTiers)
        Builder(
          builder: (context) {
            final count = report.drawsByHitCount[tier.hitCount] ?? 0;
            final tone = count == 0
                ? _StatTone.neutral
                : (tier.tier <= 2 ? _StatTone.positive : _StatTone.warning);
            return _SummaryStatTile(
              label: _pluralizeTierLabel(tier),
              value: count.toString(),
              tone: tone,
            );
          },
        ),
      _SummaryStatTile(
        label: 'Concursos analisados',
        value: report.totalDrawsChecked.toString(),
        tone: _StatTone.neutral,
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Resumo da conferência',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    LotteryModalityBadge(
                      gameType: report.gameType,
                      useFullName: true,
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: hasBestWin
                        ? colors.positiveContainer
                        : colors.subtleSurface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Melhor acerto: ${report.bestHitCount} pts',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: hasBestWin
                          ? colors.onPositiveContainer
                          : colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.hasBoundedWidth
                    ? constraints.maxWidth
                    : MediaQuery.sizeOf(context).width;
                final columns = maxWidth >= 520 ? 4 : 2;
                final rowCount = (tiles.length + columns - 1) ~/ columns;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var row = 0; row < rowCount; row++) ...[
                      if (row > 0) const SizedBox(height: AppSpacing.md),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var col = 0; col < columns; col++) ...[
                              if (col > 0) const SizedBox(width: AppSpacing.md),
                              if (row * columns + col < tiles.length)
                                Expanded(child: tiles[row * columns + col])
                              else
                                const Expanded(child: SizedBox.shrink()),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({
    required this.label,
    required this.value,
    required this.tone,
  });

  final String label;
  final String value;
  final _StatTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    final (background, labelColor, valueColor, borderColor) = switch (tone) {
      _StatTone.positive => (
        colors.positiveContainer,
        colors.onPositiveContainer,
        colors.onPositiveContainer,
        colors.positive.withValues(alpha: 0.28),
      ),
      _StatTone.warning => (
        colors.warningContainer,
        colors.onWarningContainer,
        colors.onWarningContainer,
        colors.warning.withValues(alpha: 0.30),
      ),
      _StatTone.neutral => (
        colors.subtleSurface,
        colors.textMuted,
        colorScheme.onSurface,
        colors.border,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: labelColor,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
