import 'package:material_ui/material_ui.dart';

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
        final colorScheme = theme.colorScheme;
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
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Atualizações do aplicativo',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Versão atual: v${viewModel.currentAppVersion}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: isWorking ? null : viewModel.checkForUpdates,
                      icon: const Icon(Icons.system_update_outlined),
                      label: const Text('Verificar atualizações'),
                    ),
                  ],
                ),
                if (viewModel.isCheckingUpdate) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                  const SizedBox(height: 6),
                  Text(
                    'Verificando atualizações...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (viewModel.isDownloadingUpdate) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: viewModel.updateDownloadProgress),
                  const SizedBox(height: 6),
                  Text(
                    viewModel.totalDownloadBytes != null &&
                            viewModel.totalDownloadBytes! > 0
                        ? 'Baixando: ${((viewModel.updateDownloadProgress ?? 0) * 100).round()}% '
                              '(${_formatBytesInMb(viewModel.downloadedBytes)} / '
                              '${_formatBytesInMb(viewModel.totalDownloadBytes!)})'
                        : 'Baixando: ${_formatBytesInMb(viewModel.downloadedBytes)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (viewModel.updateError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colorScheme.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            viewModel.updateError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (viewModel.updateMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: viewModel.needsInstallPermission
                          ? colorScheme.tertiaryContainer
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          viewModel.needsInstallPermission
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline,
                          color: viewModel.needsInstallPermission
                              ? colorScheme.onTertiaryContainer
                              : colorScheme.onPrimaryContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            viewModel.updateMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: viewModel.needsInstallPermission
                                  ? colorScheme.onTertiaryContainer
                                  : colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (hasUpdate && release != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Nova versão disponível: v${release.version}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.primary,
                    ),
                  ),
                  if (release.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outlineVariant),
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
                  const SizedBox(height: 12),
                  if (canDownloadApk)
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: isWorking
                              ? null
                              : viewModel.downloadAndInstallUpdate,
                          icon: const Icon(Icons.download_outlined),
                          label: const Text('Baixar e instalar atualização'),
                        ),
                      ],
                    )
                  else
                    Text(
                      'Nenhum arquivo APK disponível nesta release.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
                if (viewModel.needsInstallPermission) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Para concluir a atualização, conceda permissão de instalação para este app e toque em instalar novamente.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: viewModel.openInstallPermissionSettings,
                        icon: const Icon(Icons.settings_outlined),
                        label: const Text('Abrir permissões do Android'),
                      ),
                      FilledButton.icon(
                        onPressed: isWorking
                            ? null
                            : viewModel.retryInstallDownloadedApk,
                        icon: const Icon(Icons.install_mobile_outlined),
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
