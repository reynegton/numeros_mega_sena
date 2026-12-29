import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/check_result.dart';
import '../../../../../domain/models/draw_result.dart';
import '../../../../core/formatters/brl_formatter.dart';

/// Seção de resumo dos bilhetes no último concurso exibida no Dashboard.
class LatestTicketsSummarySection extends StatelessWidget {
  const LatestTicketsSummarySection({
    super.key,
    required this.latestDraw,
    required this.results,
  });

  final DrawResult? latestDraw;
  final List<TicketContestCheckResult> results;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final winningCount = results.where((r) => r.hasAnyWin).length;
    final pendingRateioCount =
        results.where((r) => r.isPendingOfficialRateio).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Text(
              'Bilhetes no último concurso',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (results.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (winningCount > 0)
                    _CompactTag(
                      label: '$winningCount premiado(s)',
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                    ),
                  if (pendingRateioCount > 0)
                    _CompactTag(
                      label: '$pendingRateioCount pendente(s) de rateio',
                      backgroundColor: colorScheme.tertiaryContainer,
                      foregroundColor: colorScheme.onTertiaryContainer,
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (latestDraw == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Sincronize ou registre um resultado manual para conferir seus bilhetes.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else if (results.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Nenhum bilhete cobre o concurso ${latestDraw!.contestNumber}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < results.length; i++) ...[
                _TicketResultSummaryCard(result: results[i]),
                if (i < results.length - 1) const SizedBox(height: 10),
              ],
            ],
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
    final colorScheme = theme.colorScheme;
    final ticket = result.ticket;
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!
        : 'Bilhete #${ticket.startContest}';

    final maxHits = result.gameResults.fold<int>(
      0,
      (best, game) => game.hitCount > best ? game.hitCount : best,
    );

    final (statusLabel, bg, fg) = result.isPendingOfficialRateio
        ? (
            'Pendente de rateio',
            colorScheme.tertiaryContainer,
            colorScheme.onTertiaryContainer,
          )
        : result.hasAnyWin
            ? (
                'Premiado',
                colorScheme.primaryContainer,
                colorScheme.onPrimaryContainer,
              )
            : (
                'Sem prêmio',
                colorScheme.surfaceContainerHighest,
                colorScheme.onSurfaceVariant,
              );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                _CompactTag(
                  label: statusLabel,
                  backgroundColor: bg,
                  foregroundColor: fg,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  '${ticket.games.length} jogo(s) · Melhor acerto: $maxHits',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (ticket.isBolao)
                  Text(
                    'Bolão ${ticket.myShares}/${ticket.totalShares}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            if (result.hasAnyWin) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _formatWinsSummary(result),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                  if (result.mySharePrize != null)
                    Text(
                      BrlFormatter.formatCurrency(result.mySharePrize!),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatWinsSummary(TicketContestCheckResult result) {
    final parts = <String>[];
    if (result.totalSenas > 0) parts.add('${result.totalSenas} Sena(s)');
    if (result.totalQuinas > 0) parts.add('${result.totalQuinas} Quina(s)');
    if (result.totalQuadras > 0) parts.add('${result.totalQuadras} Quadra(s)');
    return parts.join(' · ');
  }
}

class _CompactTag extends StatelessWidget {
  const _CompactTag({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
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
