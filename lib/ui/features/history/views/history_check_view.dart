import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/use_cases/historical_check_use_case.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/number_ball.dart';
import '../../../core/widgets/volante_grid.dart';
import '../view_models/history_check_view_model.dart';

/// Tela de conferência histórica offline de uma aposta contra todos os sorteios em cache.
class HistoryCheckView extends StatefulWidget {
  const HistoryCheckView({
    super.key,
    this.viewModel,
    this.initialNumbers,
  });

  final HistoryCheckViewModel? viewModel;
  final List<int>? initialNumbers;

  @override
  State<HistoryCheckView> createState() => _HistoryCheckViewState();
}

class _HistoryCheckViewState extends State<HistoryCheckView> {
  HistoryCheckViewModel? _viewModel;
  bool _initialNumbersApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resolved = widget.viewModel ?? context.read<HistoryCheckViewModel>();
    if (_viewModel != resolved) {
      _viewModel = resolved;
    }
    if (!_initialNumbersApplied && widget.initialNumbers != null) {
      _initialNumbersApplied = true;
      final numbers = widget.initialNumbers!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _viewModel == null) return;
        _viewModel!.setSelectedNumbers(numbers);
        if (_viewModel!.canCheck) {
          _viewModel!.runCheck();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant HistoryCheckView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != null && widget.viewModel != _viewModel) {
      _viewModel = widget.viewModel;
    }
    if (widget.initialNumbers != null &&
        widget.initialNumbers != oldWidget.initialNumbers) {
      final numbers = widget.initialNumbers!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _viewModel == null) return;
        _viewModel!.setSelectedNumbers(numbers);
        if (_viewModel!.canCheck) {
          _viewModel!.runCheck();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = _viewModel!;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final report = viewModel.report;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CacheHeaderCard(
                    historyCount: viewModel.historyCount,
                    isSyncing: viewModel.isSyncingHistory,
                    onSync: viewModel.syncFullHistory,
                  ),
                  if (viewModel.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    _FeedbackBanner(
                      message: viewModel.errorMessage!,
                      icon: Icons.error_outline,
                      backgroundColor: colorScheme.errorContainer,
                      foregroundColor: colorScheme.onErrorContainer,
                      onDismiss: viewModel.clearMessages,
                    ),
                  ],
                  if (viewModel.statusMessage != null) ...[
                    const SizedBox(height: 12),
                    _FeedbackBanner(
                      message: viewModel.statusMessage!,
                      icon: Icons.check_circle_outline,
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      onDismiss: viewModel.clearMessages,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (viewModel.favorites.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Carregar favorito',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final fav in viewModel.favorites)
                                  ChoiceChip(
                                    label: Text(
                                      '${fav.name} (${fav.numbers.length})',
                                    ),
                                    selected: _setsEqual(
                                      viewModel.selectedNumbers,
                                      fav.numbers.toSet(),
                                    ),
                                    onSelected: (_) =>
                                        viewModel.loadFavorite(fav),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          VolanteGrid(
                            selectedNumbers: viewModel.selectedNumbers,
                            onChanged: viewModel.setSelectedNumbers,
                            minSelection: 6,
                            maxSelection: 20,
                            title: 'Selecione suas dezenas',
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: viewModel.canCheck
                                  ? viewModel.runCheck
                                  : null,
                              icon: const Icon(Icons.history),
                              label: const Text('Conferir no histórico'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (report != null) ...[
                    const SizedBox(height: 16),
                    _ReportSummaryCard(report: report),
                    const SizedBox(height: 16),
                    if (report.winningMatches.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Nenhuma Quadra, Quina ou Sena encontrada nos ${report.totalDrawsChecked} concursos verificados.',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Concursos premiados (${report.winningMatches.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final match in report.winningMatches) ...[
                            _WinningMatchCard(
                              match: match,
                              isLoadingPrize:
                                  viewModel.loadingContestNumber ==
                                  match.draw.contestNumber,
                              onFetchPrize: () => viewModel
                                  .fetchContestPrizeDetails(
                                    match.draw.contestNumber,
                                  ),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static bool _setsEqual(Set<int> a, Set<int> b) {
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }
}

class _CacheHeaderCard extends StatelessWidget {
  const _CacheHeaderCard({
    required this.historyCount,
    required this.isSyncing,
    required this.onSync,
  });

  final int historyCount;
  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.storage_outlined, color: colorScheme.primary),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Cache histórico local',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$historyCount concurso(s) disponíveis offline',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            FilledButton.tonalIcon(
              onPressed: isSyncing ? null : onSync,
              icon: isSyncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: Text(
                isSyncing
                    ? 'Sincronizando...'
                    : 'Sincronizar histórico completo',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportSummaryCard extends StatelessWidget {
  const _ReportSummaryCard({required this.report});

  final HistoricalCheckReport report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resumo da conferência',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _SummaryStatTile(
                  label: 'Concursos verificados',
                  value: report.totalDrawsChecked.toString(),
                ),
                _SummaryStatTile(
                  label: 'Senas',
                  value: report.totalSenaDraws.toString(),
                ),
                _SummaryStatTile(
                  label: 'Quinas',
                  value: report.totalQuinaDraws.toString(),
                ),
                _SummaryStatTile(
                  label: 'Quadras',
                  value: report.totalQuadraDraws.toString(),
                ),
                _SummaryStatTile(
                  label: 'Melhor acerto',
                  value: '${report.bestHitCount} pts',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minWidth: 132),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _WinningMatchCard extends StatelessWidget {
  const _WinningMatchCard({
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

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onDismiss,
  });

  final String message;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: foregroundColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foregroundColor),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: foregroundColor, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
