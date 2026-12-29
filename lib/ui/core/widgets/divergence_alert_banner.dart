import 'package:material_ui/material_ui.dart';

import '../../../domain/models/sync_draw_outcome.dart';
import '../formatters/brl_formatter.dart';
import '../theme/app_tokens.dart';
import 'app_banner.dart';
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
    if (diff == null || !diff.hasDivergence) return const SizedBox.shrink();

    if (compact) {
      return _CompactDivergenceBanner(
        contestNumber: outcome.draw.contestNumber,
        onlyInManual: diff.onlyInManual,
        onlyInOfficial: diff.onlyInOfficial,
        onDismiss: onDismiss,
      );
    }

    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    final manualNumbers = <int>[
      ...diff.matchingNumbers,
      ...diff.onlyInManual,
    ]..sort();
    final officialNumbers = outcome.draw.numbers;

    return AppBanner(
      key: const Key('divergence_alert_banner'),
      tone: AppBannerTone.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Divergência no concurso ${outcome.draw.contestNumber}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onWarningContainer,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: colors.onWarningContainer,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onDismiss,
                child: const Text('Dispensar'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'O resultado oficial substituiu o lançamento manual provisório com dezenas diferentes.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onWarningContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Manual',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onWarningContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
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
          const SizedBox(height: AppSpacing.md),
          Text(
            'Oficial',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.onWarningContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs + 2,
            runSpacing: AppSpacing.xs + 2,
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
    final colors = AppColors.of(context);

    return AppBanner(
      key: const Key('divergence_alert_banner'),
      tone: AppBannerTone.warning,
      onDismiss: onDismiss,
      dismissTooltip: 'Fechar alerta',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Divergência detectada no concurso #$contestNumber',
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onWarningContainer,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'O resultado oficial substituiu o registro manual. '
            'Apenas no manual: ${BrlFormatter.formatNumbers(onlyInManual)}. '
            'Apenas no oficial: ${BrlFormatter.formatNumbers(onlyInOfficial)}.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onWarningContainer,
            ),
          ),
        ],
      ),
    );
  }
}
