import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/brl_formatter.dart';
import '../view_models/finance_settings_view_model.dart';

/// Tela de balanço financeiro, backup/exportação JSON/CSV e preferências do app.
class FinanceSettingsView extends StatefulWidget {
  const FinanceSettingsView({super.key, this.viewModel});

  final FinanceSettingsViewModel? viewModel;

  @override
  State<FinanceSettingsView> createState() => _FinanceSettingsViewState();
}

class _FinanceSettingsViewState extends State<FinanceSettingsView> {
  FinanceSettingsViewModel? _viewModel;
  late final TextEditingController _priceController;
  double? _lastSyncedPrice;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final resolved =
        widget.viewModel ?? context.read<FinanceSettingsViewModel>();
    if (_viewModel != resolved) {
      _viewModel = resolved;
      _syncPriceField(resolved.simpleBetPrice);
    }
  }

  @override
  void didUpdateWidget(covariant FinanceSettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != null && widget.viewModel != _viewModel) {
      _viewModel = widget.viewModel;
      _syncPriceField(widget.viewModel!.simpleBetPrice);
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  void _syncPriceField(double price) {
    if (_lastSyncedPrice == price) return;
    _lastSyncedPrice = price;
    _priceController.text = price.toStringAsFixed(2).replaceAll('.', ',');
  }

  Future<void> _handleSavePrice(FinanceSettingsViewModel viewModel) async {
    final normalized = _priceController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      viewModel.setErrorMessage('Informe um valor numérico válido.');
      return;
    }
    await viewModel.updateSimpleBetPrice(parsed);
    _lastSyncedPrice = viewModel.simpleBetPrice;
  }

  Future<void> _handleExportJson(FinanceSettingsViewModel viewModel) async {
    try {
      final jsonContent = await viewModel.buildBackupJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonContent));
      final savedUri = await FilePicker.saveFile(
        fileName: 'mega-sena-backup.json',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: 'Exportar backup JSON',
      );
      if (savedUri == null) {
        return;
      }
      viewModel.setStatusMessage('Backup JSON exportado com sucesso.');
    } catch (error) {
      viewModel.setErrorMessage('Erro ao exportar backup JSON: $error');
    }
  }

  Future<void> _handleImportJson(FinanceSettingsViewModel viewModel) async {
    try {
      final pickedFile = await FilePicker.pickFile(
        dialogTitle: 'Restaurar backup JSON',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (pickedFile == null) {
        return;
      }
      final bytes = await pickedFile.readAsBytes();
      final content = utf8.decode(bytes);
      await viewModel.restoreFromBackupJson(content);
      _syncPriceField(viewModel.simpleBetPrice);
    } catch (error) {
      viewModel.setErrorMessage('Erro ao abrir arquivo de backup: $error');
    }
  }

  Future<void> _handleExportCsv(FinanceSettingsViewModel viewModel) async {
    try {
      final csvContent = await viewModel.buildTicketsCsv();
      final bytes = Uint8List.fromList(utf8.encode(csvContent));
      final savedUri = await FilePicker.saveFile(
        fileName: 'mega-sena-bilhetes.csv',
        bytes: bytes,
        mimeType: 'text/csv',
        dialogTitle: 'Exportar bilhetes CSV',
      );
      if (savedUri == null) {
        return;
      }
      viewModel.setStatusMessage('Arquivo CSV exportado com sucesso.');
    } catch (error) {
      viewModel.setErrorMessage('Erro ao exportar CSV: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = _viewModel!;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        _syncPriceField(viewModel.simpleBetPrice);
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final summary = viewModel.summary;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (viewModel.errorMessage != null) ...[
                    _StatusBanner(
                      message: viewModel.errorMessage!,
                      icon: Icons.error_outline,
                      backgroundColor: colorScheme.errorContainer,
                      foregroundColor: colorScheme.onErrorContainer,
                      onDismiss: viewModel.clearMessages,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (viewModel.statusMessage != null) ...[
                    _StatusBanner(
                      message: viewModel.statusMessage!,
                      icon: Icons.check_circle_outline,
                      backgroundColor: colorScheme.primaryContainer,
                      foregroundColor: colorScheme.onPrimaryContainer,
                      onDismiss: viewModel.clearMessages,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Card(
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
                              for (final modality
                                  in TicketModalityFilter.values)
                                ChoiceChip(
                                  label: Text(modality.label),
                                  selected: viewModel.filter == modality,
                                  onSelected: (_) =>
                                      viewModel.setFilter(modality),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _MetricCard(
                                label: 'Total Investido',
                                value: BrlFormatter.formatCurrency(
                                  summary.totalSpent,
                                ),
                              ),
                              _MetricCard(
                                label: 'Total Ganho (minhas cotas)',
                                value: BrlFormatter.formatCurrency(
                                  summary.totalWon,
                                ),
                                valueColor: colorScheme.primary,
                              ),
                              _MetricCard(
                                label: 'Saldo Líquido',
                                value: BrlFormatter.formatCurrency(
                                  summary.netBalance,
                                ),
                                valueColor: summary.netBalance < 0
                                    ? colorScheme.error
                                    : colorScheme.primary,
                              ),
                              _MetricCard(
                                label: 'ROI %',
                                value: BrlFormatter.formatPercent(
                                  summary.roiPercent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              _PillBadge(
                                label: 'Senas: ${summary.totalSenas}',
                              ),
                              _PillBadge(
                                label: 'Quinas: ${summary.totalQuinas}',
                              ),
                              _PillBadge(
                                label: 'Quadras: ${summary.totalQuadras}',
                              ),
                              _PillBadge(
                                label:
                                    'Bilhetes: ${summary.totalTickets}',
                              ),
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
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme
                                                .onTertiaryContainer,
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
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Backup e Exportação',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Exporte ou restaure seus bilhetes, favoritos, sorteios manuais e preferências.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              FilledButton.icon(
                                onPressed: viewModel.isBusy
                                    ? null
                                    : () => _handleExportJson(viewModel),
                                icon: const Icon(Icons.download),
                                label: const Text('Exportar backup (.json)'),
                              ),
                              OutlinedButton.icon(
                                onPressed: viewModel.isBusy
                                    ? null
                                    : () => _handleImportJson(viewModel),
                                icon: const Icon(Icons.upload_file),
                                label: const Text('Restaurar backup (.json)'),
                              ),
                              OutlinedButton.icon(
                                onPressed: viewModel.isBusy
                                    ? null
                                    : () => _handleExportCsv(viewModel),
                                icon: const Icon(Icons.table_chart_outlined),
                                label: const Text('Exportar bilhetes (.csv)'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preferências',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SizedBox(
                                width: 220,
                                child: TextField(
                                  controller: _priceController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    labelText: 'Valor da aposta simples (6)',
                                    prefixText: r'R$ ',
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () => _handleSavePrice(viewModel),
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('Salvar valor'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tema',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'system',
                                label: Text('Sistema'),
                                icon: Icon(Icons.brightness_auto_outlined),
                              ),
                              ButtonSegment(
                                value: 'light',
                                label: Text('Claro'),
                                icon: Icon(Icons.light_mode_outlined),
                              ),
                              ButtonSegment(
                                value: 'dark',
                                label: Text('Escuro'),
                                icon: Icon(Icons.dark_mode_outlined),
                              ),
                            ],
                            selected: {viewModel.themeMode},
                            onSelectionChanged: (selection) {
                              if (selection.isNotEmpty) {
                                viewModel.updateThemeMode(selection.first);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (viewModel.isAndroidUpdaterSupported) ...[
                    const SizedBox(height: 16),
                    _AppUpdatesCard(viewModel: viewModel),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppUpdatesCard extends StatelessWidget {
  const _AppUpdatesCard({required this.viewModel});

  final FinanceSettingsViewModel viewModel;

  String _formatBytesInMb(int bytes) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  @override
  Widget build(BuildContext context) {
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
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      constraints: const BoxConstraints(minWidth: 180),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor ?? colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  const _PillBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onDismiss,
  });

  final String message;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: foregroundColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: foregroundColor),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: foregroundColor, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
