import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/volante_grid.dart';
import '../view_models/history_check_view_model.dart';
import 'widgets/cache_header_card.dart';
import 'widgets/history_feedback_banner.dart';
import 'widgets/report_summary_card.dart';
import 'widgets/winning_match_card.dart';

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
                  CacheHeaderCard(
                    historyCount: viewModel.historyCount,
                    isSyncing: viewModel.isSyncingHistory,
                    onSync: viewModel.syncFullHistory,
                  ),
                  if (viewModel.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    HistoryFeedbackBanner(
                      message: viewModel.errorMessage!,
                      icon: Icons.error_outline,
                      backgroundColor: colorScheme.errorContainer,
                      foregroundColor: colorScheme.onErrorContainer,
                      onDismiss: viewModel.clearMessages,
                    ),
                  ],
                  if (viewModel.statusMessage != null) ...[
                    const SizedBox(height: 12),
                    HistoryFeedbackBanner(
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
                    ReportSummaryCard(report: report),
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
                            WinningMatchCard(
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
