import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/draw_result.dart';
import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/lottery_selector.dart';
import '../../../../core/widgets/number_ball.dart';

/// Card do último concurso exibido no Dashboard, com sincronização e rateio.
class LatestDrawCard extends StatelessWidget {
  const LatestDrawCard({
    super.key,
    required this.draw,
    required this.isSyncing,
    required this.onSync,
    this.gameType = LotteryGameType.megaSena,
  });

  final DrawResult? draw;
  final bool isSyncing;
  final VoidCallback onSync;
  final LotteryGameType gameType;

  @override
  Widget build(BuildContext context) {
    final currentDraw = draw;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final isWide = maxWidth >= 520;

            if (currentDraw == null) {
              return _EmptyDrawContent(
                gameType: gameType,
                isWide: isWide,
                isSyncing: isSyncing,
                onSync: onSync,
              );
            }

            return _PopulatedDrawContent(
              draw: currentDraw,
              maxWidth: maxWidth,
              isWide: isWide,
              isSyncing: isSyncing,
              onSync: onSync,
            );
          },
        ),
      ),
    );
  }
}

class _EmptyDrawContent extends StatelessWidget {
  const _EmptyDrawContent({
    required this.gameType,
    required this.isWide,
    required this.isSyncing,
    required this.onSync,
  });

  final LotteryGameType gameType;
  final bool isWide;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final accent = colors.accentFor(gameType);

    final iconBox = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.border),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.cloud_download_outlined,
        color: accent.foreground,
        size: 22,
      ),
    );

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Nenhum concurso salvo ainda',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            LotteryModalityBadge(gameType: gameType),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Sincronize para baixar o último resultado oficial ou use a Conferência Rápida / Manual.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.textMuted,
          ),
        ),
      ],
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          iconBox,
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: textBlock),
          const SizedBox(width: AppSpacing.lg),
          _SyncButton(isSyncing: isSyncing, onPressed: onSync),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            iconBox,
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Nenhum concurso salvo ainda',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  LotteryModalityBadge(gameType: gameType),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Sincronize para baixar o último resultado oficial ou use a Conferência Rápida / Manual.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _SyncButton(isSyncing: isSyncing, onPressed: onSync),
      ],
    );
  }
}

class _PopulatedDrawContent extends StatelessWidget {
  const _PopulatedDrawContent({
    required this.draw,
    required this.maxWidth,
    required this.isWide,
    required this.isSyncing,
    required this.onSync,
  });

  final DrawResult draw;
  final double maxWidth;
  final bool isWide;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    final headerInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Concurso ${draw.contestNumber}',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LotteryModalityBadge(gameType: draw.gameType),
            Text(
              BrlFormatter.formatDate(draw.drawDate),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            _SourceBadge(source: draw.source),
          ],
        ),
      ],
    );

    final spec = draw.gameType.spec;
    final hasSecondaryDraw =
        spec.hasSecondaryDraw &&
        draw.secondaryNumbers != null &&
        draw.secondaryNumbers!.isNotEmpty;
    final ballSize = draw.numbers.length > 10
        ? (isWide ? 38.0 : 34.0)
        : (isWide ? 44.0 : 40.0);

    final prizeTiers = <_PrizeTierData>[
      for (final tier in draw.effectivePrizeTiers)
        if (tier.prize != null ||
            (tier.tier == 1 &&
                draw.accumulated == true &&
                (tier.winners ?? 0) == 0))
          _PrizeTierData(
            label: tier.label,
            prize: tier.prize ?? 0.0,
            winners: tier.winners,
            accumulated:
                tier.tier == 1 &&
                draw.accumulated == true &&
                (tier.winners ?? 0) == 0,
          ),
    ];

    final secondaryPrizeTiers = <_PrizeTierData>[
      if (spec.hasSecondaryDraw && draw.secondaryPrizeTiers != null)
        for (final tier in draw.secondaryPrizeTiers!)
          if (tier.prize != null)
            _PrizeTierData(
              label: tier.label,
              prize: tier.prize!,
              winners: tier.winners,
            ),
    ];

    final hasFooter = draw.nextContestNumber != null ||
        draw.estimatedNextPrize != null ||
        draw.nextDrawDate != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (maxWidth >= 340)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: headerInfo),
              const SizedBox(width: AppSpacing.md),
              _SyncButton(isSyncing: isSyncing, onPressed: onSync),
            ],
          )
        else ...[
          headerInfo,
          const SizedBox(height: AppSpacing.md),
          _SyncButton(isSyncing: isSyncing, onPressed: onSync),
        ],
        const SizedBox(height: AppSpacing.xl),
        if (hasSecondaryDraw) ...[
          Text(
            '1º sorteio',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: isWide ? AppSpacing.md : AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final number in draw.numbers)
              NumberBall(
                number: number,
                size: ballSize,
                state: draw.isProvisionalManual
                    ? BallState.manual
                    : BallState.drawn,
              ),
          ],
        ),
        if (hasSecondaryDraw) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            '2º sorteio',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: isWide ? AppSpacing.md : AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final number in draw.secondaryNumbers!)
                NumberBall(
                  number: number,
                  size: ballSize,
                  state: draw.isProvisionalManual
                      ? BallState.manual
                      : BallState.drawn,
                ),
            ],
          ),
        ],
        if (prizeTiers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(
            hasSecondaryDraw ? 'Rateio (1º sorteio)' : 'Rateio',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PrizeBreakdownStrip(
            tiers: prizeTiers,
            isWide: isWide,
          ),
        ],
        if (secondaryPrizeTiers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Rateio (2º sorteio)',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PrizeBreakdownStrip(
            tiers: secondaryPrizeTiers,
            isWide: isWide,
          ),
        ],
        if (hasFooter) ...[
          const SizedBox(height: AppSpacing.md),
          _NextDrawFooter(
            draw: draw,
            isWide: isWide,
          ),
        ],
      ],
    );
  }
}

class _SyncButton extends StatelessWidget {
  const _SyncButton({required this.isSyncing, required this.onPressed});

  final bool isSyncing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isSyncing ? null : onPressed,
      icon: isSyncing
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.sync, size: 18),
      label: Text(isSyncing ? 'Sincronizando...' : 'Sincronizar'),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.source});

  final DrawSource source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final isManual = source == DrawSource.manual;

    final backgroundColor =
        isManual ? colors.manualContainer : colors.positiveContainer;
    final foregroundColor =
        isManual ? colors.onManualContainer : colors.onPositiveContainer;
    final borderColor = (isManual ? colors.manual : colors.positive)
        .withValues(alpha: 0.25);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        isManual ? 'Manual / Provisório' : 'Oficial',
        style: theme.textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _PrizeTierData {
  const _PrizeTierData({
    required this.label,
    required this.prize,
    this.winners,
    this.accumulated = false,
  });

  final String label;
  final double prize;
  final int? winners;
  final bool accumulated;
}

class _PrizeBreakdownStrip extends StatelessWidget {
  const _PrizeBreakdownStrip({
    required this.tiers,
    required this.isWide,
  });

  final List<_PrizeTierData> tiers;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    final useHorizontalRow = isWide && tiers.length <= 4;

    return Container(
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: useHorizontalRow
          ? IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < tiers.length; i++) ...[
                    if (i > 0)
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: colors.border,
                      ),
                    Expanded(
                      child: _PrizeTierCell(
                        tier: tiers[i],
                        compactHorizontal: false,
                      ),
                    ),
                  ],
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < tiers.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.border,
                    ),
                  _PrizeTierCell(
                    tier: tiers[i],
                    compactHorizontal: true,
                  ),
                ],
              ],
            ),
    );
  }
}

class _PrizeTierCell extends StatelessWidget {
  const _PrizeTierCell({
    required this.tier,
    required this.compactHorizontal,
  });

  final _PrizeTierData tier;
  final bool compactHorizontal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    final valueText =
        tier.accumulated ? 'Acumulou' : BrlFormatter.formatCurrency(tier.prize);
    final valueColor =
        tier.accumulated ? colors.warning : theme.colorScheme.onSurface;
    final winnersText = (!tier.accumulated && tier.winners != null)
        ? '${tier.winners} ganhador(es)'
        : null;

    if (compactHorizontal) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tier.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (winnersText != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      winnersText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              valueText,
              style: theme.textTheme.titleSmall?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tier.label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            valueText,
            style: theme.textTheme.titleMedium?.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (winnersText != null) ...[
            const SizedBox(height: 2),
            Text(
              winnersText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NextDrawFooter extends StatelessWidget {
  const _NextDrawFooter({
    required this.draw,
    required this.isWide,
  });

  final DrawResult draw;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    final nextInfo = Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (draw.nextContestNumber != null)
          Text(
            'Próximo: Concurso ${draw.nextContestNumber}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        if (draw.nextDrawDate != null)
          Text(
            BrlFormatter.formatDate(draw.nextDrawDate),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );

    final accent = colors.accentFor(draw.gameType);
    final estimateWidget = draw.estimatedNextPrize != null
        ? Text(
            'Estimativa: ${BrlFormatter.formatCurrency(draw.estimatedNextPrize!)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: accent.foreground,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          )
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: isWide && estimateWidget != null
          ? Row(
              children: [
                Expanded(child: nextInfo),
                const SizedBox(width: AppSpacing.md),
                estimateWidget,
              ],
            )
          : Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                nextInfo,
                ?estimateWidget,
              ],
            ),
    );
  }
}
