import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/lottery_selector.dart';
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

  static PrizeTierSpec? _tierForHits(LotterySpec spec, int hits) {
    for (final tier in spec.prizeTiers) {
      if (tier.hitCount == hits) return tier;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final draw = match.draw;
    final spec = draw.gameType.spec;
    final breakdown = match.prizeBreakdown;
    final secondaryBreakdown = match.secondaryPrizeBreakdown;
    final matchedSet = match.matchedNumbers.toSet();
    final hasSecondary =
        spec.hasSecondaryDraw && draw.secondaryNumbers != null;

    final primaryTier = _tierForHits(spec, match.hitCount);
    final secondaryTier = hasSecondary
        ? _tierForHits(spec, match.secondaryHitCount)
        : null;

    final PrizeTierSpec? bestTier;
    final int bestHitCount;
    if (primaryTier != null && secondaryTier != null) {
      if (secondaryTier.tier < primaryTier.tier) {
        bestTier = secondaryTier;
        bestHitCount = match.secondaryHitCount;
      } else {
        bestTier = primaryTier;
        bestHitCount = match.hitCount;
      }
    } else if (primaryTier != null) {
      bestTier = primaryTier;
      bestHitCount = match.hitCount;
    } else {
      bestTier = secondaryTier;
      bestHitCount = match.secondaryHitCount;
    }

    final isTopTier = bestTier != null && bestTier.tier <= 2;
    final tierBadgeText = bestTier == null
        ? '${match.hitCount} acertos'
        : (bestTier.label.contains('acerto')
              ? bestTier.label
              : '${bestTier.label} ($bestHitCount acertos)');

    final badgeBg = isTopTier
        ? colors.positiveContainer
        : colors.warningContainer;
    final badgeFg = isTopTier
        ? colors.onPositiveContainer
        : colors.onWarningContainer;

    final primaryGross = breakdown.grossPrize;
    final secondaryGross = secondaryBreakdown?.grossPrize;
    final totalGrossPrize = (primaryGross == null && secondaryGross == null)
        ? null
        : (primaryGross ?? 0.0) + (secondaryGross ?? 0.0);
    final hasPrize = draw.hasPrizeBreakdown && totalGrossPrize != null;

    final hasAccumulatedWarning =
        breakdown.senaAccumulatedWarning ||
        (secondaryBreakdown?.senaAccumulatedWarning ?? false);
    final mainTierLabel = spec.prizeTiers
        .firstWhere(
          (tier) => tier.canAccumulate,
          orElse: () => spec.prizeTiers.first,
        )
        .label;
    final ballSize = draw.numbers.length > 10 ? 32.0 : 36.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              children: [
                Wrap(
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
                    LotteryModalityBadge(gameType: draw.gameType),
                  ],
                ),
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
                    tierBadgeText,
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
            if (hasSecondary) ...[
              Text(
                '1º sorteio (${match.hitCount} acertos)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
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
                    size: ballSize,
                  ),
              ],
            ),
            if (hasSecondary) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                '2º sorteio (${match.secondaryHitCount} acertos)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final number in draw.secondaryNumbers!)
                    NumberBall(
                      number: number,
                      state: match.secondaryMatchedNumbers.contains(number)
                          ? BallState.matched
                          : BallState.normal,
                      size: ballSize,
                    ),
                ],
              ),
            ],
            if (hasAccumulatedWarning) ...[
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
                        draw.gameType == LotteryGameType.megaSena
                            ? 'Sena acumulada neste concurso (rateio da Sena zerado / 0 ganhadores oficiais).'
                            : 'Faixa principal ($mainTierLabel) acumulada neste concurso (rateio zerado / 0 ganhadores oficiais).',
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
                          BrlFormatter.formatCurrency(totalGrossPrize),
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
