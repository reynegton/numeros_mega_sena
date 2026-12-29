import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/file_picker_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../settings/view_models/app_update_view_model.dart';
import '../../settings/view_models/settings_view_model.dart';
import '../view_models/finance_view_model.dart';
import 'widgets/app_updates_card.dart';
import 'widgets/financial_summary_section.dart';
import 'widgets/preferences_backup_section.dart';

/// Tela de balanço financeiro, backup/exportação JSON/CSV e preferências do app.
class FinanceSettingsView extends StatelessWidget {
  const FinanceSettingsView({
    super.key,
    this.financeViewModel,
    this.settingsViewModel,
    this.appUpdateViewModel,
    this.filePickerService,
  });

  final FinanceViewModel? financeViewModel;
  final SettingsViewModel? settingsViewModel;
  final AppUpdateViewModel? appUpdateViewModel;
  final FilePickerService? filePickerService;

  @override
  Widget build(BuildContext context) {
    final resolvedFinance =
        financeViewModel ?? context.read<FinanceViewModel>();
    final resolvedSettings =
        settingsViewModel ?? context.read<SettingsViewModel>();
    final resolvedAppUpdate =
        appUpdateViewModel ?? context.read<AppUpdateViewModel>();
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
                  title: 'Financeiro & Configurações',
                  subtitle: 'Balanço de apostas, preferências e backup local',
                ),
                const SizedBox(height: AppSpacing.lg),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    resolvedFinance,
                    resolvedSettings,
                  ]),
                  builder: (context, _) {
                    final hasFinanceError =
                        resolvedFinance.errorMessage != null;
                    final hasSettingsError =
                        resolvedSettings.errorMessage != null;
                    final hasSettingsStatus =
                        resolvedSettings.statusMessage != null;

                    if (!hasFinanceError &&
                        !hasSettingsError &&
                        !hasSettingsStatus) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasFinanceError) ...[
                          AppBanner(
                            tone: AppBannerTone.error,
                            message: resolvedFinance.errorMessage!,
                            onDismiss: resolvedFinance.clearError,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (hasSettingsError) ...[
                          AppBanner(
                            tone: AppBannerTone.error,
                            message: resolvedSettings.errorMessage!,
                            onDismiss: resolvedSettings.clearMessages,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (hasSettingsStatus) ...[
                          AppBanner(
                            tone: AppBannerTone.success,
                            message: resolvedSettings.statusMessage!,
                            onDismiss: resolvedSettings.clearMessages,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                      ],
                    );
                  },
                ),
                FinancialSummarySection(viewModel: resolvedFinance),
                const SizedBox(height: AppSpacing.lg),
                PreferencesBackupSection(
                  viewModel: resolvedSettings,
                  filePickerService: filePickerService,
                ),
                ListenableBuilder(
                  listenable: resolvedAppUpdate,
                  builder: (context, _) {
                    if (!resolvedAppUpdate.isAndroidUpdaterSupported) {
                      return const SizedBox.shrink();
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: AppSpacing.lg),
                        AppUpdatesCard(viewModel: resolvedAppUpdate),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
