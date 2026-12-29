import 'package:material_ui/material_ui.dart';

import '../../../domain/models/sync_draw_outcome.dart';
import '../formatters/brl_formatter.dart';
import 'number_ball.dart';

/// Banner reutilizável de alerta quando uma sincronização oficial substitui
/// um sorteio manual provisório com dezenas divergentes.
class DivergenceAlertBanner extends StatelessWidget {
  const DivergenceAlertBanner({
    super.key,
    required this.outcome,
    required this.onDismiss,
    this.compact = false,
  });

  final SyncDrawOutcome outcome;
  final VoidCallback onDismiss;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final diff = outcome.diff;
    if (diff == null) return const SizedBox.shrink();

    if (compact) {
      return _CompactDivergenceBanner(
        contestNumber: outcome.draw.contestNumber,
        onlyInManual: diff.onlyInManual,
        onlyInOfficial: diff.onlyInOfficial,
        onDismiss: onDismiss,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final manualNumbers = <int>[
      ...diff.matchingNumbers,
      ...diff.onlyInManual,
    ]..sort();
    final officialNumbers = outcome.draw.numbers;

    return Card(
      key: const Key('divergence_alert_banner'),
      color: colorScheme.tertiaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.tertiary.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: colorScheme.onTertiaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Divergência no concurso ${outcome.draw.contestNumber}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onDismiss,
                  child: const Text('Dispensar'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'O resultado oficial substituiu o lançamento manual provisório com dezenas diferentes.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Manual',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final number in manualNumbers)
                  NumberBall(
                    number: number,
                    size: 32,
                    state: diff.onlyInManual.contains(number)
                        ? BallState.manual
                        : BallState.normal,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Oficial',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: colorScheme.onTertiaryContainer,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final number in officialNumbers)
                  NumberBall(
                    number: number,
                    size: 32,
                    state: diff.onlyInOfficial.contains(number)
                        ? BallState.matched
                        : BallState.drawn,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactDivergenceBanner extends StatelessWidget {
  const _CompactDivergenceBanner({
    required this.contestNumber,
    required this.onlyInManual,
    required this.onlyInOfficial,
    required this.onDismiss,
  });

  final int contestNumber;
  final List<int> onlyInManual;
  final List<int> onlyInOfficial;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      key: const Key('divergence_alert_banner'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Divergência detectada no concurso #$contestNumber',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'O resultado oficial substituiu o registro manual. '
                  'Apenas no manual: ${BrlFormatter.formatNumbers(onlyInManual)}. '
                  'Apenas no oficial: ${BrlFormatter.formatNumbers(onlyInOfficial)}.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar alerta',
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: colorScheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}
