import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/file_picker_service.dart';
import '../../settings/view_models/app_update_view_model.dart';
import '../../settings/view_models/settings_view_model.dart';
import '../view_models/finance_view_model.dart';
import 'widgets/app_updates_card.dart';
import 'widgets/finance_metric_widgets.dart';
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListenableBuilder(
                listenable: Listenable.merge([
                  resolvedFinance,
                  resolvedSettings,
                ]),
                builder: (context, _) {
                  final colorScheme = Theme.of(context).colorScheme;
                  final hasFinanceError = resolvedFinance.errorMessage != null;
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
                        FinanceStatusBanner(
                          message: resolvedFinance.errorMessage!,
                          icon: Icons.error_outline,
                          backgroundColor: colorScheme.errorContainer,
                          foregroundColor: colorScheme.onErrorContainer,
                          onDismiss: resolvedFinance.clearError,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (hasSettingsError) ...[
                        FinanceStatusBanner(
                          message: resolvedSettings.errorMessage!,
                          icon: Icons.error_outline,
                          backgroundColor: colorScheme.errorContainer,
                          foregroundColor: colorScheme.onErrorContainer,
                          onDismiss: resolvedSettings.clearMessages,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (hasSettingsStatus) ...[
                        FinanceStatusBanner(
                          message: resolvedSettings.statusMessage!,
                          icon: Icons.check_circle_outline,
                          backgroundColor: colorScheme.primaryContainer,
                          foregroundColor: colorScheme.onPrimaryContainer,
                          onDismiss: resolvedSettings.clearMessages,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                },
              ),
              FinancialSummarySection(viewModel: resolvedFinance),
              const SizedBox(height: 16),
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
                      const SizedBox(height: 16),
                      AppUpdatesCard(viewModel: resolvedAppUpdate),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
