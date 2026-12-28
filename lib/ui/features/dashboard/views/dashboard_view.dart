import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/number_ball.dart';
import '../view_models/dashboard_view_model.dart';
import 'quick_check_sheet.dart';

/// Tela principal (Dashboard) com último concurso, alerta de divergência,
/// acesso ao Modo Ansiedade e resumo imediato dos bilhetes.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.viewModel});

  final DashboardViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final outcome = viewModel.lastSyncOutcome;
        final showDivergence = outcome?.diff?.hasDivergence == true;

        return SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (viewModel.errorMessage != null) ...[
                    _ErrorBanner(message: viewModel.errorMessage!),
                    const SizedBox(height: 12),
                  ],
                  if (showDivergence && outcome != null) ...[
                    _DivergenceAlertBanner(
                      outcome: outcome,
                      onDismiss: viewModel.dismissDivergenceAlert,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _LatestDrawCard(
                    draw: viewModel.latestDraw,
                    isSyncing: viewModel.isSyncing,
                    onSync: viewModel.syncLatest,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      key: const Key('quick_check_button'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                      ),
                      onPressed: () {
                        QuickCheckSheet.show(context, viewModel: viewModel);
                      },
                      icon: const Icon(Icons.bolt_outlined),
                      label: const Text('Conferência Rápida / Manual'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _LatestTicketsSummarySection(
                    latestDraw: viewModel.latestDraw,
                    results: viewModel.latestContestResults,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      color: colorScheme.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colorScheme.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DivergenceAlertBanner extends StatelessWidget {
  const _DivergenceAlertBanner({
    required this.outcome,
    required this.onDismiss,
  });

  final SyncDrawOutcome outcome;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final diff = outcome.diff!;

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

class _LatestDrawCard extends StatelessWidget {
  const _LatestDrawCard({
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
                      Icon(Icons.cloud_download_outlined,
                          color: colorScheme.primary),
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

class _LatestTicketsSummarySection extends StatelessWidget {
  const _LatestTicketsSummarySection({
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
