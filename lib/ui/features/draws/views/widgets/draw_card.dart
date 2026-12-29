import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/draw_result.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/widgets/number_ball.dart';

/// Card de exibição de um concurso na listagem de sorteios.
class DrawCard extends StatelessWidget {
  const DrawCard({
    super.key,
    required this.draw,
    this.onEditManual,
    this.onDeleteManual,
  });

  final DrawResult draw;
  final VoidCallback? onEditManual;
  final VoidCallback? onDeleteManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isManual = draw.isProvisionalManual;

    final badgeBackground = isManual
        ? colorScheme.tertiaryContainer
        : colorScheme.primaryContainer;
    final badgeForeground = isManual
        ? colorScheme.onTertiaryContainer
        : colorScheme.onPrimaryContainer;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Concurso #${draw.contestNumber}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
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
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isManual ? 'Manual / Provisório' : 'Oficial',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeForeground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final number in draw.numbers)
                  NumberBall(
                    number: number,
                    state: isManual ? BallState.manual : BallState.drawn,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (draw.hasPrizeBreakdown)
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  if (draw.senaPrize != null)
                    _PrizeChip(
                      label: 'Sena',
                      value: BrlFormatter.formatCurrency(draw.senaPrize!),
                    ),
                  if (draw.quinaPrize != null)
                    _PrizeChip(
                      label: 'Quina',
                      value: BrlFormatter.formatCurrency(draw.quinaPrize!),
                    ),
                  if (draw.quadraPrize != null)
                    _PrizeChip(
                      label: 'Quadra',
                      value: BrlFormatter.formatCurrency(draw.quadraPrize!),
                    ),
                ],
              )
            else
              Text(
                'Sem rateio',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            if (isManual) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onEditManual,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: onDeleteManual,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    label: Text(
                      'Excluir',
                      style: TextStyle(color: colorScheme.error),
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
}

class _PrizeChip extends StatelessWidget {
  const _PrizeChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodySmall,
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
