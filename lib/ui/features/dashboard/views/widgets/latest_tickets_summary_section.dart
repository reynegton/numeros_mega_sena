import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/check_result.dart';
import '../../../../../domain/models/draw_result.dart';
import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/lottery_selector.dart';

/// Seção de resumo dos bilhetes no último concurso exibida no Dashboard.
class LatestTicketsSummarySection extends StatelessWidget {
  const LatestTicketsSummarySection({
    super.key,
    required this.latestDraw,
    required this.results,
    this.hasAnyLatestDraw = false,
  });

  final DrawResult? latestDraw;
  final List<TicketContestCheckResult> results;
  final bool hasAnyLatestDraw;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    final winningCount = results.where((r) => r.hasAnyWin).length;
    final pendingRateioCount =
        results.where((r) => r.isPendingOfficialRateio).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              'Bilhetes no último concurso',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (results.isNotEmpty)
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (winningCount > 0)
                    _SummaryIndicator(
                      label: '$winningCount premiado(s)',
                      color: colors.positive,
                    ),
                  if (pendingRateioCount > 0)
                    _SummaryIndicator(
                      label: '$pendingRateioCount pendente(s) de rateio',
                      color: colors.warning,
                    ),
                  if (winningCount == 0 && pendingRateioCount == 0)
                    Text(
                      '${results.length} conferido(s)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (results.isNotEmpty)
          Column(
            children: [
              for (var i = 0; i < results.length; i++) ...[
                _TicketResultSummaryCard(result: results[i]),
                if (i < results.length - 1)
                  const SizedBox(height: AppSpacing.sm),
              ],
            ],
          )
        else if (latestDraw == null && !hasAnyLatestDraw)
          const Card(
            child: AppEmptyState(
              scrollable: false,
              icon: Icons.confirmation_number_outlined,
              title: 'Aguardando resultado',
              description:
                  'Sincronize ou registre um resultado manual para conferir seus bilhetes.',
            ),
          )
        else
          Card(
            child: AppEmptyState(
              scrollable: false,
              icon: Icons.receipt_long_outlined,
              title: 'Nenhum bilhete neste concurso',
              description: latestDraw != null
                  ? 'Nenhum bilhete cobre o concurso ${latestDraw!.contestNumber}.'
                  : 'Nenhum bilhete cobre o último concurso sincronizado.',
            ),
          ),
      ],
    );
  }
}

class _SummaryIndicator extends StatelessWidget {
  const _SummaryIndicator({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _TicketResultSummaryCard extends StatelessWidget {
  const _TicketResultSummaryCard({required this.result});

  final TicketContestCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final ticket = result.ticket;
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!
        : 'Bilhete #${ticket.startContest}';

    final candidates = result.hasAnyWin
        ? result.gameResults.where((game) => game.isWinner)
        : result.gameResults;
    final maxHits = candidates.fold<int>(
      0,
      (best, game) {
        final primaryHits = game.hitCount;
        final secondaryHits = ticket.gameType.spec.hasSecondaryDraw
            ? game.secondaryHitCount
            : 0;
        final gameBest = primaryHits > secondaryHits
            ? primaryHits
            : secondaryHits;
        return gameBest > best ? gameBest : best;
      },
    );

    final statusWidget = result.isPendingOfficialRateio
        ? _StatusBadge(
            label: 'Pendente de rateio',
            backgroundColor: colors.warningContainer,
            foregroundColor: colors.onWarningContainer,
            borderColor: colors.warning.withValues(alpha: 0.25),
          )
        : result.hasAnyWin
            ? _StatusBadge(
                label: 'Premiado',
                backgroundColor: colors.positiveContainer,
                foregroundColor: colors.onPositiveContainer,
                borderColor: colors.positive.withValues(alpha: 0.25),
              )
            : Text(
                'Sem prêmio',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                statusWidget,
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LotteryModalityBadge(gameType: ticket.gameType),
                Text(
                  'Concurso #${result.drawResult.contestNumber} · '
                  '${ticket.games.length} jogo(s) · Melhor acerto: $maxHits',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (ticket.isBolao)
                  Text(
                    'Bolão ${ticket.myShares}/${ticket.totalShares}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            if (result.hasAnyWin) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: colors.positiveContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      _formatWinsSummary(result),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onPositiveContainer,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (result.mySharePrize != null)
                      Text(
                        BrlFormatter.formatCurrency(result.mySharePrize!),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onPositiveContainer,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatWinsSummary(TicketContestCheckResult result) {
    final gameType = result.ticket.gameType;
    if (gameType == LotteryGameType.megaSena) {
      final parts = <String>[];
      if (result.totalSenas > 0) parts.add('${result.totalSenas} Sena(s)');
      if (result.totalQuinas > 0) parts.add('${result.totalQuinas} Quina(s)');
      if (result.totalQuadras > 0) parts.add('${result.totalQuadras} Quadra(s)');
      return parts.join(' · ');
    }

    final counts = result.totalCountsByHit;
    final parts = <String>[];
    for (final tier in gameType.spec.prizeTiers) {
      final count = counts[tier.hitCount] ?? 0;
      if (count > 0) {
        parts.add('${count}x ${tier.label}');
      }
    }
    return parts.join(' · ');
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
