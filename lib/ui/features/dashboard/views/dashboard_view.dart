import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/draw_result.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/divergence_alert_banner.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/dashboard_view_model.dart';
import 'quick_check_sheet.dart';
import 'widgets/latest_draw_card.dart';
import 'widgets/latest_tickets_summary_section.dart';

/// Tela principal (Dashboard) com último concurso, alerta de divergência,
/// acesso ao Modo Ansiedade e resumo imediato dos bilhetes.
class DashboardView extends StatelessWidget {
  const DashboardView({super.key, required this.viewModel});

  final DashboardViewModel viewModel;

  String _buildSubtitle(DrawResult? draw) {
    if (draw == null) {
      return 'Acompanhe sorteios e confira seus jogos';
    }
    if (draw.drawDate != null) {
      return 'Último concurso #${draw.contestNumber} · ${BrlFormatter.formatDate(draw.drawDate)}';
    }
    return 'Último concurso #${draw.contestNumber}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final outcome = viewModel.lastSyncOutcome;
        final showDivergence = outcome?.diff?.hasDivergence == true;

        return SafeArea(
          child: SingleChildScrollView(
            child: PageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: 'Início',
                    subtitle: _buildSubtitle(viewModel.latestDraw),
                    trailing: FilledButton.icon(
                      key: const Key('quick_check_button'),
                      onPressed: () {
                        QuickCheckSheet.show(context, viewModel: viewModel);
                      },
                      icon: const Icon(Icons.bolt_outlined, size: 18),
                      label: const Text('Conferência Rápida / Manual'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (viewModel.errorMessage != null) ...[
                    AppBanner(
                      tone: AppBannerTone.error,
                      message: viewModel.errorMessage!,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (showDivergence && outcome != null) ...[
                    DivergenceAlertBanner(
                      outcome: outcome,
                      onDismiss: viewModel.dismissDivergenceAlert,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  LatestDrawCard(
                    draw: viewModel.latestDraw,
                    isSyncing: viewModel.isSyncing,
                    onSync: viewModel.syncLatest,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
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
