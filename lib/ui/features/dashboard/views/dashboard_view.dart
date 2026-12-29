import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/divergence_alert_banner.dart';
import '../view_models/dashboard_view_model.dart';
import 'quick_check_sheet.dart';
import 'widgets/latest_draw_card.dart';
import 'widgets/latest_tickets_summary_section.dart';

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
                    DivergenceAlertBanner(
                      outcome: outcome,
                      onDismiss: viewModel.dismissDivergenceAlert,
                    ),
                    const SizedBox(height: 12),
                  ],
                  LatestDrawCard(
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
                  LatestTicketsSummarySection(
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
