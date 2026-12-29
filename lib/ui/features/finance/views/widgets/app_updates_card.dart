import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';
import '../../../settings/view_models/app_update_view_model.dart';

/// Card de verificação, download e instalação de atualizações Android do aplicativo.
class AppUpdatesCard extends StatelessWidget {
  const AppUpdatesCard({super.key, required this.viewModel});

  final AppUpdateViewModel viewModel;

  String _formatBytesInMb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = AppColors.of(context);
        final updateResult = viewModel.updateCheckResult;
        final release = updateResult?.latestRelease;
        final hasUpdate = updateResult?.hasUpdate ?? false;
        final isWorking =
            viewModel.isCheckingUpdate || viewModel.isDownloadingUpdate;
        final canDownloadApk =
            viewModel.isAndroidUpdaterSupported &&
            (release?.apkDownloadUrl?.isNotEmpty ?? false);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Atualizações do aplicativo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Versão atual: v${viewModel.currentAppVersion}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: isWorking ? null : viewModel.checkForUpdates,
                      icon: const Icon(Icons.system_update_outlined, size: 18),
                      label: const Text('Verificar atualizações'),
                    ),
                  ],
                ),
                if (viewModel.isCheckingUpdate) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor: colors.subtleSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    'Verificando atualizações...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
                if (viewModel.isDownloadingUpdate) ...[
                  const SizedBox(height: AppSpacing.md),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: LinearProgressIndicator(
                      value: viewModel.updateDownloadProgress,
                      minHeight: 6,
                      backgroundColor: colors.subtleSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    viewModel.totalDownloadBytes != null &&
                            viewModel.totalDownloadBytes! > 0
                        ? 'Baixando: ${((viewModel.updateDownloadProgress ?? 0) * 100).round()}% '
                              '(${_formatBytesInMb(viewModel.downloadedBytes)} / '
                              '${_formatBytesInMb(viewModel.totalDownloadBytes!)})'
                        : 'Baixando: ${_formatBytesInMb(viewModel.downloadedBytes)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                if (viewModel.updateError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppBanner(
                    tone: AppBannerTone.error,
                    message: viewModel.updateError!,
                  ),
                ],
                if (viewModel.updateMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppBanner(
                    tone: viewModel.needsInstallPermission
                        ? AppBannerTone.warning
                        : AppBannerTone.success,
                    message: viewModel.updateMessage!,
                  ),
                ],
                if (hasUpdate && release != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Nova versão disponível: v${release.version}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.positive,
                    ),
                  ),
                  if (release.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: colors.subtleSurface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: colors.border),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 140),
                        child: SingleChildScrollView(
                          child: Text(
                            release.notes,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (canDownloadApk)
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.icon(
                          onPressed: isWorking
                              ? null
                              : viewModel.downloadAndInstallUpdate,
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: const Text('Baixar e instalar atualização'),
                        ),
                      ],
                    )
                  else
                    Text(
                      'Nenhum arquivo APK disponível nesta release.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                ],
                if (viewModel.needsInstallPermission) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Para concluir a atualização, conceda permissão de instalação para este app e toque em instalar novamente.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: viewModel.openInstallPermissionSettings,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Abrir permissões do Android'),
                      ),
                      FilledButton.icon(
                        onPressed: isWorking
                            ? null
                            : viewModel.retryInstallDownloadedApk,
                        icon: const Icon(Icons.install_mobile_outlined, size: 18),
                        label: const Text('Instalar APK baixado'),
                      ),
                    ],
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
