import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/brl_formatter.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';
import '../../view_models/finance_view_model.dart';
import 'finance_metric_widgets.dart';

/// Seção de filtros por modalidade e cartões de balanço financeiro.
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

        return Card(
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
        );
      },
    );
  }
}
