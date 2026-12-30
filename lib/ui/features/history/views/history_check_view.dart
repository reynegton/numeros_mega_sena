import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../domain/models/lottery_game_type.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/page_scaffold.dart';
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
    this.initialGameType,
  });

  final HistoryCheckViewModel? viewModel;
  final List<int>? initialNumbers;
  final LotteryGameType? initialGameType;

  @override
  State<HistoryCheckView> createState() => _HistoryCheckViewState();
}

class _HistoryCheckViewState extends State<HistoryCheckView> {
  HistoryCheckViewModel? _viewModel;
  bool _initialNumbersApplied = false;

  void _applyInitialSelection(List<int> numbers, LotteryGameType? gameType) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _viewModel == null) return;
      if (gameType != null) {
        _viewModel!.setSelectedGameType(gameType);
      }
      _viewModel!.setSelectedNumbers(numbers);
      if (_viewModel!.canCheck) {
        _viewModel!.runCheck();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resolved = widget.viewModel ?? context.read<HistoryCheckViewModel>();
    if (_viewModel != resolved) {
      _viewModel = resolved;
    }
    if (!_initialNumbersApplied && widget.initialNumbers != null) {
      _initialNumbersApplied = true;
      _applyInitialSelection(widget.initialNumbers!, widget.initialGameType);
    }
  }

  @override
  void didUpdateWidget(covariant HistoryCheckView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != null && widget.viewModel != _viewModel) {
      _viewModel = widget.viewModel;
    }
    if (widget.initialNumbers != null &&
        (widget.initialNumbers != oldWidget.initialNumbers ||
            widget.initialGameType != oldWidget.initialGameType)) {
      _applyInitialSelection(widget.initialNumbers!, widget.initialGameType);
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
        final colors = AppColors.of(context);
        final report = viewModel.report;

        return ColoredBox(
          color: colors.canvas,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.hasBoundedHeight
                          ? constraints.maxHeight
                          : 0,
                    ),
                    child: PageContainer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const PageHeader(
                            title: 'Conferência Histórica',
                            subtitle:
                                'Confira suas dezenas offline contra todo o histórico salvo no dispositivo.',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          LotteryFilterBar.requiredLottery(
                            selected: viewModel.selectedGameType,
                            onSelected: viewModel.setSelectedGameType,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          CacheHeaderCard(
                            gameType: viewModel.selectedGameType,
                            historyCount: viewModel.historyCount,
                            isSyncing: viewModel.isSyncingHistory,
                            onSync: viewModel.syncFullHistory,
                          ),
                          if (viewModel.errorMessage != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            HistoryFeedbackBanner(
                              tone: AppBannerTone.error,
                              message: viewModel.errorMessage!,
                              onDismiss: viewModel.clearMessages,
                            ),
                          ],
                          if (viewModel.statusMessage != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            HistoryFeedbackBanner(
                              tone: AppBannerTone.success,
                              message: viewModel.statusMessage!,
                              onDismiss: viewModel.clearMessages,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          if (viewModel.favorites.isNotEmpty) ...[
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Carregar favorito',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: colorScheme.onSurface,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Wrap(
                                      spacing: AppSpacing.sm,
                                      runSpacing: AppSpacing.sm,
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
                            const SizedBox(height: AppSpacing.lg),
                          ],
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  VolanteGrid(
                                    gameType: viewModel.selectedGameType,
                                    selectedNumbers: viewModel.selectedNumbers,
                                    onChanged: viewModel.setSelectedNumbers,
                                    title: 'Selecione suas dezenas',
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: FilledButton.icon(
                                      onPressed: viewModel.canCheck
                                          ? viewModel.runCheck
                                          : null,
                                      icon: const Icon(Icons.history, size: 18),
                                      label: const Text(
                                        'Conferir no histórico',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (report != null) ...[
                            const SizedBox(height: AppSpacing.xl),
                            ReportSummaryCard(report: report),
                            const SizedBox(height: AppSpacing.lg),
                            if (report.winningMatches.isEmpty)
                              Card(
                                child: AppEmptyState(
                                  scrollable: false,
                                  icon: Icons.info_outline,
                                  title: 'Nenhum concurso premiado',
                                  description:
                                      report.gameType ==
                                          LotteryGameType.megaSena
                                      ? 'Nenhuma Quadra, Quina ou Sena encontrada nos ${report.totalDrawsChecked} concursos verificados.'
                                      : 'Nenhuma faixa premiada encontrada nos ${report.totalDrawsChecked} concursos verificados.',
                                ),
                              )
                            else
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Concursos premiados (${report.winningMatches.length})',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: colorScheme.onSurface,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  for (var i = 0;
                                      i < report.winningMatches.length;
                                      i++) ...[
                                    WinningMatchCard(
                                      match: report.winningMatches[i],
                                      isLoadingPrize:
                                          viewModel.loadingContestNumber ==
                                          report
                                              .winningMatches[i]
                                              .draw
                                              .contestNumber,
                                      onFetchPrize: () => viewModel
                                          .fetchContestPrizeDetails(
                                            report
                                                .winningMatches[i]
                                                .draw
                                                .contestNumber,
                                          ),
                                    ),
                                    if (i < report.winningMatches.length - 1)
                                      const SizedBox(height: AppSpacing.md),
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
