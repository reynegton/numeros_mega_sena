import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/financial_summary.dart';
import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';
import '../../../../core/widgets/lottery_selector.dart';
import '../../view_models/finance_view_model.dart';
import 'finance_metric_widgets.dart';

/// Seção de filtros por modalidade, cartões de balanço financeiro e resumo por loteria.
class FinancialSummarySection extends StatelessWidget {
  const FinancialSummarySection({
    super.key,
    required this.viewModel,
  });

  final FinanceViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final colors = AppColors.of(context);
        final summary = viewModel.summary;
        final byGameType = viewModel.summaryByGameType;
        final showBreakdown =
            viewModel.gameTypeFilter == null && byGameType.isNotEmpty;
        final showSenaTiers =
            viewModel.gameTypeFilter == null ||
            viewModel.gameTypeFilter == LotteryGameType.megaSena ||
            viewModel.gameTypeFilter == LotteryGameType.duplaSena;

        final metricCards = [
          FinanceMetricCard(
            label: 'Total Investido',
            value: BrlFormatter.formatCurrency(summary.totalSpent),
          ),
          FinanceMetricCard(
            label: 'Total Ganho (minhas cotas)',
            value: BrlFormatter.formatCurrency(summary.totalWon),
            valueColor: colors.positive,
          ),
          FinanceMetricCard(
            label: 'Saldo Líquido',
            value: BrlFormatter.formatCurrency(summary.netBalance),
            valueColor: summary.netBalance < 0
                ? colorScheme.error
                : colors.positive,
          ),
          FinanceMetricCard(
            label: 'ROI %',
            value: BrlFormatter.formatPercent(summary.roiPercent),
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Balanço Financeiro',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LotteryFilterBar(
                      selected: viewModel.gameTypeFilter,
                      onSelected: viewModel.setGameTypeFilter,
                      includeAll: true,
                      allLabel: 'Todas',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final modality in TicketModalityFilter.values)
                          ChoiceChip(
                            label: Text(modality.label),
                            selected: viewModel.filter == modality,
                            onSelected: (_) => viewModel.setFilter(modality),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 680) {
                          return IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: metricCards[0]),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(child: metricCards[1]),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(child: metricCards[2]),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(child: metricCards[3]),
                              ],
                            ),
                          );
                        }

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: metricCards[0]),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(child: metricCards[1]),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            IntrinsicHeight(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(child: metricCards[2]),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(child: metricCards[3]),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FinanceSummaryStrip(
                      senas: summary.totalSenas,
                      quinas: summary.totalQuinas,
                      quadras: summary.totalQuadras,
                      tickets: summary.totalTickets,
                      checkedContestsCount: summary.checkedContestsCount,
                      pendingContestsCount: summary.pendingContestsCount,
                      showSenaTiers: showSenaTiers,
                    ),
                    if (summary.pendingPrizeConfirmations > 0) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppBanner(
                        tone: AppBannerTone.warning,
                        icon: Icons.pending_actions_outlined,
                        message:
                            '${summary.pendingPrizeConfirmations} prêmio(s) aguardando rateio oficial para entrar no total ganho.',
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (showBreakdown) ...[
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Resumo por Modalidade',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      for (var i = 0; i < byGameType.entries.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sm),
                        _ModalitySummaryRow(
                          gameType: byGameType.entries.elementAt(i).key,
                          summary: byGameType.entries.elementAt(i).value,
                          onTap: () => viewModel.setGameTypeFilter(
                            byGameType.entries.elementAt(i).key,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ModalitySummaryRow extends StatelessWidget {
  const _ModalitySummaryRow({
    required this.gameType,
    required this.summary,
    required this.onTap,
  });

  final LotteryGameType gameType;
  final FinancialSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final balanceColor = summary.netBalance < 0
        ? colorScheme.error
        : colors.positive;
    final ticketsLabel =
        '${summary.totalTickets} ${summary.totalTickets == 1 ? 'bilhete' : 'bilhetes'}';

    final spentMetric = _BreakdownMetric(
      label: 'Investido',
      value: BrlFormatter.formatCurrency(summary.totalSpent),
    );
    final wonMetric = _BreakdownMetric(
      label: 'Ganho',
      value: BrlFormatter.formatCurrency(summary.totalWon),
      valueColor: colors.positive,
    );
    final balanceMetric = _BreakdownMetric(
      label: 'Saldo',
      value: BrlFormatter.formatCurrency(summary.netBalance),
      valueColor: balanceColor,
    );
    final roiMetric = _BreakdownMetric(
      label: 'ROI %',
      value: BrlFormatter.formatPercent(summary.roiPercent),
    );

    return Material(
      color: colors.subtleSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 680) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LotteryModalityBadge(
                            gameType: gameType,
                            useFullName: true,
                          ),
                          Text(
                            ticketsLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 2, child: spentMetric),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 2, child: wonMetric),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 2, child: balanceMetric),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: roiMetric),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: colors.textMuted,
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            LotteryModalityBadge(
                              gameType: gameType,
                              useFullName: true,
                            ),
                            Text(
                              ticketsLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.textMuted,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(child: spentMetric),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: wonMetric),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(child: balanceMetric),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: roiMetric),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BreakdownMetric extends StatelessWidget {
  const _BreakdownMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor ?? colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
