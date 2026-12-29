import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/draw_result.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/widgets/number_ball.dart';

/// Card do último concurso exibido no Dashboard, com sincronização e rateio.
class LatestDrawCard extends StatelessWidget {
  const LatestDrawCard({
    super.key,
    required this.draw,
    required this.isSyncing,
    required this.onSync,
  });

  final DrawResult? draw;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentDraw = draw;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: currentDraw == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.cloud_download_outlined,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Nenhum concurso salvo ainda',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sincronize para baixar o último resultado oficial ou use a Conferência Rápida / Manual.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SyncButton(isSyncing: isSyncing, onPressed: onSync),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Concurso ${currentDraw.contestNumber}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                BrlFormatter.formatDate(currentDraw.drawDate),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              _SourceBadge(source: currentDraw.source),
                            ],
                          ),
                        ],
                      ),
                      _SyncButton(isSyncing: isSyncing, onPressed: onSync),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final number in currentDraw.numbers)
                        NumberBall(
                          number: number,
                          size: 42,
                          state: currentDraw.isProvisionalManual
                              ? BallState.manual
                              : BallState.drawn,
                        ),
                    ],
                  ),
                  if (currentDraw.hasPrizeBreakdown) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    Text(
                      'Rateio',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (currentDraw.senaPrize != null)
                          _PrizeTierTile(
                            label: 'Sena',
                            prize: currentDraw.senaPrize!,
                            winners: currentDraw.senaWinners,
                            accumulated: currentDraw.accumulated == true &&
                                (currentDraw.senaWinners ?? 0) == 0,
                          ),
                        if (currentDraw.quinaPrize != null)
                          _PrizeTierTile(
                            label: 'Quina',
                            prize: currentDraw.quinaPrize!,
                            winners: currentDraw.quinaWinners,
                          ),
                        if (currentDraw.quadraPrize != null)
                          _PrizeTierTile(
                            label: 'Quadra',
                            prize: currentDraw.quadraPrize!,
                            winners: currentDraw.quadraWinners,
                          ),
                      ],
                    ),
                  ],
                  if (currentDraw.nextContestNumber != null ||
                      currentDraw.estimatedNextPrize != null ||
                      currentDraw.nextDrawDate != null) ...[
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (currentDraw.nextContestNumber != null)
                          Text(
                            'Próximo: Concurso ${currentDraw.nextContestNumber}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (currentDraw.nextDrawDate != null)
                          Text(
                            BrlFormatter.formatDate(currentDraw.nextDrawDate),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        if (currentDraw.estimatedNextPrize != null)
                          Text(
                            'Estimativa: ${BrlFormatter.formatCurrency(currentDraw.estimatedNextPrize!)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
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
    final colorScheme = theme.colorScheme;
    final isManual = source == DrawSource.manual;

    final backgroundColor = isManual
        ? colorScheme.tertiaryContainer
        : colorScheme.primaryContainer;
    final foregroundColor = isManual
        ? colorScheme.onTertiaryContainer
        : colorScheme.onPrimaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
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

class _PrizeTierTile extends StatelessWidget {
  const _PrizeTierTile({
    required this.label,
    required this.prize,
    this.winners,
    this.accumulated = false,
  });

  final String label;
  final double prize;
  final int? winners;
  final bool accumulated;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            accumulated ? 'Acumulou' : BrlFormatter.formatCurrency(prize),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (!accumulated && winners != null)
            Text(
              '$winners ganhador(es)',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
