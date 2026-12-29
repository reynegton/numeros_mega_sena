import 'package:material_ui/material_ui.dart';

import '../../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/number_ball.dart';

/// Card de concurso premiado encontrado durante a conferência histórica.
class WinningMatchCard extends StatelessWidget {
  const WinningMatchCard({
    super.key,
    required this.match,
    required this.isLoadingPrize,
    required this.onFetchPrize,
  });

  final HistoricalMatch match;
  final bool isLoadingPrize;
  final VoidCallback onFetchPrize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final draw = match.draw;
    final breakdown = match.prizeBreakdown;
    final matchedSet = match.matchedNumbers.toSet();
    final isTopTier = match.hitCount >= 5;
    final tierLabel = switch (match.hitCount) {
      6 => 'Sena',
      5 => 'Quina',
      _ => 'Quadra',
    };

    final badgeBg = isTopTier
        ? colors.positiveContainer
        : colors.warningContainer;
    final badgeFg = isTopTier
        ? colors.onPositiveContainer
        : colors.onWarningContainer;

    final hasPrize = draw.hasPrizeBreakdown && breakdown.grossPrize != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Concurso ${draw.contestNumber}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        BrlFormatter.formatDate(draw.drawDate),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '$tierLabel (${match.hitCount} acertos)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final number in draw.numbers)
                  NumberBall(
                    number: number,
                    state: matchedSet.contains(number)
                        ? BallState.matched
                        : BallState.normal,
                    size: 36,
                  ),
              ],
            ),
            if (breakdown.senaAccumulatedWarning) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: colors.warningContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: colors.onWarningContainer,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Sena acumulada neste concurso (rateio da Sena zerado / 0 ganhadores oficiais).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onWarningContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              decoration: BoxDecoration(
                color: colors.subtleSurface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.hasBoundedWidth
                      ? constraints.maxWidth
                      : MediaQuery.sizeOf(context).width;
                  final isWide = maxWidth >= 420;

                  if (hasPrize) {
                    return Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          'Prêmio estimado',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          BrlFormatter.formatCurrency(breakdown.grossPrize!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.onPositiveContainer,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    );
                  }

                  final pendingText = Text(
                    'Rateio oficial não carregado no cache local.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  );

                  final fetchButton = OutlinedButton.icon(
                    onPressed: isLoadingPrize ? null : onFetchPrize,
                    icon: isLoadingPrize
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Consultar rateio'),
                  );

                  if (isWide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: pendingText),
                        const SizedBox(width: AppSpacing.md),
                        fetchButton,
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      pendingText,
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: fetchButton,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
