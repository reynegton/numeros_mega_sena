import 'package:material_ui/material_ui.dart';

import '../../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../../core/theme/app_tokens.dart';

enum _StatTone { neutral, positive, warning }

/// Card de resumo da conferência histórica offline.
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({super.key, required this.report});

  final HistoricalCheckReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final hasBestWin = report.bestHitCount >= 4;

    final tiles = [
      _SummaryStatTile(
        label: 'Senas',
        value: report.totalSenaDraws.toString(),
        tone: report.totalSenaDraws > 0
            ? _StatTone.positive
            : _StatTone.neutral,
      ),
      _SummaryStatTile(
        label: 'Quinas',
        value: report.totalQuinaDraws.toString(),
        tone: report.totalQuinaDraws > 0
            ? _StatTone.positive
            : _StatTone.neutral,
      ),
      _SummaryStatTile(
        label: 'Quadras',
        value: report.totalQuadraDraws.toString(),
        tone: report.totalQuadraDraws > 0
            ? _StatTone.warning
            : _StatTone.neutral,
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
                Text(
                  'Resumo da conferência',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
                final isWide = maxWidth >= 520;

                if (isWide) {
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.md),
                          Expanded(child: tiles[i]),
                        ],
                      ],
                    ),
                  );
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: tiles[1]),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[2]),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(child: tiles[3]),
                        ],
                      ),
                    ),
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
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
