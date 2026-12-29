import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/draw_result.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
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
    final colors = AppColors.of(context);
    final isManual = draw.isProvisionalManual;

    final badgeBackground = isManual
        ? colors.manualContainer
        : colors.positiveContainer;
    final badgeForeground = isManual
        ? colors.onManualContainer
        : colors.onPositiveContainer;
    final badgeBorder = isManual
        ? colors.manual.withValues(alpha: 0.28)
        : colors.positive.withValues(alpha: 0.28);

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
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Concurso #${draw.contestNumber}',
                        style: theme.textTheme.titleMedium?.copyWith(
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
                    horizontal: 10,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: badgeBorder),
                  ),
                  child: Text(
                    isManual ? 'Manual / Provisório' : 'Oficial',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeForeground,
                      fontWeight: FontWeight.w600,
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
                    state: isManual ? BallState.manual : BallState.drawn,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (draw.hasPrizeBreakdown)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (draw.senaPrize != null)
                      _PrizeItem(
                        label: 'Sena',
                        value: BrlFormatter.formatCurrency(draw.senaPrize!),
                      ),
                    if (draw.quinaPrize != null)
                      _PrizeItem(
                        label: 'Quina',
                        value: BrlFormatter.formatCurrency(draw.quinaPrize!),
                      ),
                    if (draw.quadraPrize != null)
                      _PrizeItem(
                        label: 'Quadra',
                        value: BrlFormatter.formatCurrency(draw.quadraPrize!),
                      ),
                  ],
                ),
              )
            else
              Text(
                'Sem rateio',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            if (isManual) ...[
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: onEditManual,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: onDeleteManual,
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.error,
                    ),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    label: const Text('Excluir'),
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

class _PrizeItem extends StatelessWidget {
  const _PrizeItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodySmall,
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
