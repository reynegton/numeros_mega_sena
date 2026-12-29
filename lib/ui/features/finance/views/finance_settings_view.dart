import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/finance_view_model.dart';
import 'widgets/financial_summary_section.dart';

/// Tela de balanço financeiro de apostas, retorno e prêmios por modalidade.
class FinanceView extends StatelessWidget {
  const FinanceView({
    super.key,
    this.financeViewModel,
  });

  final FinanceViewModel? financeViewModel;

  @override
  Widget build(BuildContext context) {
    final resolvedFinance =
        financeViewModel ?? context.read<FinanceViewModel>();
    final colors = AppColors.of(context);

    return ColoredBox(
      color: colors.canvas,
      child: SafeArea(
        child: SingleChildScrollView(
          child: PageContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageHeader(
                  title: 'Financeiro',
                  subtitle: 'Balanço de apostas, retorno e prêmios por modalidade',
                ),
                const SizedBox(height: AppSpacing.lg),
                ListenableBuilder(
                  listenable: resolvedFinance,
                  builder: (context, _) {
                    if (resolvedFinance.errorMessage == null) {
                      return const SizedBox.shrink();
                    }

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AppBanner(
                        tone: AppBannerTone.error,
                        message: resolvedFinance.errorMessage!,
                        onDismiss: resolvedFinance.clearError,
                      ),
                    );
                  },
                ),
                FinancialSummarySection(viewModel: resolvedFinance),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
