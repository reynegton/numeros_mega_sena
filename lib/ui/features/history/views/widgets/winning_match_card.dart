import 'package:material_ui/material_ui.dart';

import '../../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../../core/formatters/brl_formatter.dart';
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
    final draw = match.draw;
    final breakdown = match.prizeBreakdown;
    final matchedSet = match.matchedNumbers.toSet();
    final tierLabel = switch (match.hitCount) {
      6 => 'Sena',
      5 => 'Quina',
      _ => 'Quadra',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Concurso ${draw.contestNumber}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      BrlFormatter.formatDate(draw.drawDate),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$tierLabel (${match.hitCount} acertos)',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final number in draw.numbers)
                  NumberBall(
                    number: number,
                    state: matchedSet.contains(number)
                        ? BallState.matched
                        : BallState.drawn,
                    size: 34,
                  ),
              ],
            ),
            if (breakdown.senaAccumulatedWarning) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: colorScheme.onTertiaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sena acumulada neste concurso (rateio da Sena zerado / 0 ganhadores oficiais).',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onTertiaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                if (draw.hasPrizeBreakdown && breakdown.grossPrize != null)
                  Text(
                    'Prêmio estimado: ${BrlFormatter.formatCurrency(breakdown.grossPrize!)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  )
                else
                  Text(
                    'Rateio oficial não carregado no cache local.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (!draw.hasPrizeBreakdown)
                  OutlinedButton.icon(
                    onPressed: isLoadingPrize ? null : onFetchPrize,
                    icon: isLoadingPrize
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Consultar rateio'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
