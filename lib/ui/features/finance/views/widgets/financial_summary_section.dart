import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/brl_formatter.dart';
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
        final summary = viewModel.summary;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Balanço Financeiro',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final modality in TicketModalityFilter.values)
                      ChoiceChip(
                        label: Text(modality.label),
                        selected: viewModel.filter == modality,
                        onSelected: (_) => viewModel.setFilter(modality),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FinanceMetricCard(
                      label: 'Total Investido',
                      value: BrlFormatter.formatCurrency(summary.totalSpent),
                    ),
                    FinanceMetricCard(
                      label: 'Total Ganho (minhas cotas)',
                      value: BrlFormatter.formatCurrency(summary.totalWon),
                      valueColor: colorScheme.primary,
                    ),
                    FinanceMetricCard(
                      label: 'Saldo Líquido',
                      value: BrlFormatter.formatCurrency(summary.netBalance),
                      valueColor: summary.netBalance < 0
                          ? colorScheme.error
                          : colorScheme.primary,
                    ),
                    FinanceMetricCard(
                      label: 'ROI %',
                      value: BrlFormatter.formatPercent(summary.roiPercent),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FinancePillBadge(label: 'Senas: ${summary.totalSenas}'),
                    FinancePillBadge(label: 'Quinas: ${summary.totalQuinas}'),
                    FinancePillBadge(label: 'Quadras: ${summary.totalQuadras}'),
                    FinancePillBadge(label: 'Bilhetes: ${summary.totalTickets}'),
                  ],
                ),
                if (summary.pendingPrizeConfirmations > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.pending_actions_outlined,
                          color: colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${summary.pendingPrizeConfirmations} prêmio(s) aguardando rateio oficial para entrar no total ganho.',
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
              ],
            ),
          ),
        );
      },
    );
  }
}
