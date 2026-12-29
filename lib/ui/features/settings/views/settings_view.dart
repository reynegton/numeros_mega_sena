import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/services/file_picker_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../../finance/views/widgets/app_updates_card.dart';
import '../../finance/views/widgets/preferences_backup_section.dart';
import '../view_models/app_update_view_model.dart';
import '../view_models/settings_view_model.dart';

/// Tela de configurações do aplicativo, backup local e atualizações.
class SettingsView extends StatelessWidget {
  const SettingsView({
    super.key,
    this.settingsViewModel,
    this.appUpdateViewModel,
    this.filePickerService,
  });

  final SettingsViewModel? settingsViewModel;
  final AppUpdateViewModel? appUpdateViewModel;
  final FilePickerService? filePickerService;

  @override
  Widget build(BuildContext context) {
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
                  title: 'Configurações',
                  subtitle:
                      'Preferências do aplicativo, backup local e atualizações',
                ),
                const SizedBox(height: AppSpacing.lg),
                ListenableBuilder(
                  listenable: resolvedSettings,
                  builder: (context, _) {
                    final hasSettingsError =
                        resolvedSettings.errorMessage != null;
                    final hasSettingsStatus =
                        resolvedSettings.statusMessage != null;

                    if (!hasSettingsError && !hasSettingsStatus) {
                      return const SizedBox.shrink();
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
