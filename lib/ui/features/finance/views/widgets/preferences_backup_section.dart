import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../core/services/file_picker_service.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/lottery_selector.dart';
import '../../../settings/view_models/settings_view_model.dart';

/// Seção de backup/exportação JSON/CSV e preferências do aplicativo.
class PreferencesBackupSection extends StatefulWidget {
  const PreferencesBackupSection({
    super.key,
    required this.viewModel,
    this.filePickerService,
  });

  final SettingsViewModel viewModel;
  final FilePickerService? filePickerService;

  @override
  State<PreferencesBackupSection> createState() =>
      _PreferencesBackupSectionState();
}

class _PreferencesBackupSectionState extends State<PreferencesBackupSection> {
  late final Map<LotteryGameType, TextEditingController> _priceControllers;
  final Map<LotteryGameType, double?> _lastSyncedPrices = {};

  @override
  void initState() {
    super.initState();
    _priceControllers = {
      for (final gameType in LotteryGameType.values)
        gameType: TextEditingController(),
    };
    _syncAllPriceFields(widget.viewModel);
    widget.viewModel.addListener(_handleViewModelChanged);
  }

  @override
  void didUpdateWidget(covariant PreferencesBackupSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != oldWidget.viewModel) {
      oldWidget.viewModel.removeListener(_handleViewModelChanged);
      widget.viewModel.addListener(_handleViewModelChanged);
      _lastSyncedPrices.clear();
      _syncAllPriceFields(widget.viewModel);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_handleViewModelChanged);
    for (final controller in _priceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _handleViewModelChanged() {
    if (!mounted) return;
    _syncAllPriceFields(widget.viewModel);
  }

  void _syncAllPriceFields(SettingsViewModel viewModel) {
    for (final gameType in LotteryGameType.values) {
      _syncPriceField(gameType, viewModel.simpleBetPriceFor(gameType));
    }
  }

  void _syncPriceField(LotteryGameType gameType, double price) {
    if (_lastSyncedPrices[gameType] == price) return;
    _lastSyncedPrices[gameType] = price;
    _priceControllers[gameType]!.text = price
        .toStringAsFixed(2)
        .replaceAll('.', ',');
  }

  FilePickerService _resolveFilePickerService() {
    if (widget.filePickerService != null) {
      return widget.filePickerService!;
    }
    try {
      return context.read<FilePickerService>();
    } on ProviderNotFoundException {
      return const FilePickerService();
    }
  }

  Future<void> _handleSavePriceFor(LotteryGameType gameType) async {
    final normalized = _priceControllers[gameType]!.text.trim().replaceAll(
      ',',
      '.',
    );
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      widget.viewModel.setErrorMessage('Informe um valor numérico válido.');
      return;
    }
    await widget.viewModel.updateSimpleBetPriceFor(gameType, parsed);
    if (!mounted) return;
    _lastSyncedPrices[gameType] = widget.viewModel.simpleBetPriceFor(gameType);
  }

  Future<void> _handleSaveAllPrices() async {
    final parsedValues = <LotteryGameType, double>{};
    for (final gameType in LotteryGameType.values) {
      final raw = _priceControllers[gameType]!.text.trim().replaceAll(',', '.');
      final parsed = double.tryParse(raw);
      if (parsed == null || parsed.isNaN || !parsed.isFinite || parsed < 0) {
        widget.viewModel.setErrorMessage(
          'Informe um valor numérico válido para ${gameType.spec.displayName}.',
        );
        return;
      }
      parsedValues[gameType] = parsed;
    }

    for (final entry in parsedValues.entries) {
      final current = widget.viewModel.simpleBetPriceFor(entry.key);
      if (current != entry.value) {
        await widget.viewModel.updateSimpleBetPriceFor(entry.key, entry.value);
        if (!mounted) return;
        if (widget.viewModel.errorMessage != null) return;
        _lastSyncedPrices[entry.key] = widget.viewModel.simpleBetPriceFor(
          entry.key,
        );
      }
    }

    if (!mounted) return;
    widget.viewModel.setStatusMessage(
      'Valores das apostas simples atualizados.',
    );
  }

  Future<void> _handleResetDefaults() async {
    await widget.viewModel.resetAllSimpleBetPrices();
    if (!mounted) return;
    _lastSyncedPrices.clear();
    _syncAllPriceFields(widget.viewModel);
  }

  Future<void> _handleExportJson() async {
    final filePicker = _resolveFilePickerService();
    try {
      final jsonContent = await widget.viewModel.buildBackupJson();
      if (!mounted) return;
      final savedUri = await filePicker.saveTextFile(
        dialogTitle: 'Exportar backup JSON',
        fileName: 'mega-sena-backup.json',
        content: jsonContent,
        allowedExtensions: const ['json'],
      );
      if (!mounted || savedUri == null) {
        return;
      }
      widget.viewModel.setStatusMessage('Backup JSON exportado com sucesso.');
    } catch (error) {
      widget.viewModel.setErrorMessage('Erro ao exportar backup JSON: $error');
    }
  }

  Future<void> _handleImportJson() async {
    final filePicker = _resolveFilePickerService();
    try {
      final content = await filePicker.pickTextFile(
        dialogTitle: 'Restaurar backup JSON',
        allowedExtensions: const ['json'],
        allowMalformed: false,
      );
      if (content == null) {
        return;
      }
      await widget.viewModel.restoreFromBackupJson(content);
      if (!mounted) return;
      _syncAllPriceFields(widget.viewModel);
    } catch (error) {
      widget.viewModel.setErrorMessage('Erro ao abrir arquivo de backup: $error');
    }
  }

  Future<void> _handleExportCsv() async {
    final filePicker = _resolveFilePickerService();
    try {
      final csvContent = await widget.viewModel.buildTicketsCsv();
      if (!mounted) return;
      final savedUri = await filePicker.saveTextFile(
        dialogTitle: 'Exportar bilhetes CSV',
        fileName: 'mega-sena-bilhetes.csv',
        content: csvContent,
        allowedExtensions: const ['csv'],
      );
      if (!mounted || savedUri == null) {
        return;
      }
      widget.viewModel.setStatusMessage('Arquivo CSV exportado com sucesso.');
    } catch (error) {
      widget.viewModel.setErrorMessage('Erro ao exportar CSV: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final theme = Theme.of(context);
        final colors = AppColors.of(context);
        final isBusy = viewModel.isBusy;

        return Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preferências',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Valores de Aposta Simples',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (var i = 0; i < LotteryGameType.values.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      _SimpleBetPriceRow(
                        gameType: LotteryGameType.values[i],
                        controller:
                            _priceControllers[LotteryGameType.values[i]]!,
                        enabled: !isBusy,
                        onSave: () =>
                            _handleSavePriceFor(LotteryGameType.values[i]),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: isBusy ? null : _handleSaveAllPrices,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Salvar valores'),
                        ),
                        OutlinedButton.icon(
                          onPressed: isBusy ? null : _handleResetDefaults,
                          icon: const Icon(Icons.restart_alt, size: 18),
                          label: const Text('Restaurar padrões'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Tema',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'system',
                          label: Text(
                            'Sistema',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          icon: Icon(Icons.brightness_auto_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: 'light',
                          label: Text(
                            'Claro',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          icon: Icon(Icons.light_mode_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: 'dark',
                          label: Text(
                            'Escuro',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          icon: Icon(Icons.dark_mode_outlined, size: 18),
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
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backup e Exportação',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Exporte ou restaure seus bilhetes, favoritos, sorteios manuais e preferências.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final exportJsonBtn = FilledButton.icon(
                          onPressed: viewModel.isBusy ? null : _handleExportJson,
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Exportar backup (.json)'),
                        );
                        final importJsonBtn = OutlinedButton.icon(
                          onPressed: viewModel.isBusy ? null : _handleImportJson,
                          icon: const Icon(Icons.upload_file, size: 18),
                          label: const Text('Restaurar backup (.json)'),
                        );
                        final exportCsvBtn = OutlinedButton.icon(
                          onPressed: viewModel.isBusy ? null : _handleExportCsv,
                          icon: const Icon(Icons.table_chart_outlined, size: 18),
                          label: const Text('Exportar bilhetes (.csv)'),
                        );

                        if (constraints.maxWidth < 460) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              exportJsonBtn,
                              const SizedBox(height: AppSpacing.sm),
                              importJsonBtn,
                              const SizedBox(height: AppSpacing.sm),
                              exportCsvBtn,
                            ],
                          );
                        }

                        return Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          children: [
                            exportJsonBtn,
                            importJsonBtn,
                            exportCsvBtn,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SimpleBetPriceRow extends StatelessWidget {
  const _SimpleBetPriceRow({
    required this.gameType,
    required this.controller,
    required this.enabled,
    required this.onSave,
  });

  final LotteryGameType gameType;
  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final spec = gameType.spec;
    final label = gameType == LotteryGameType.megaSena
        ? 'Valor da aposta simples (6)'
        : 'Valor da aposta simples (${spec.minBetNumbers})';

    final badge = LotteryModalityBadge(
      gameType: gameType,
      useFullName: true,
    );

    final field = TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(
        fontFeatures: [FontFeature.tabularFigures()],
      ),
      onSubmitted: enabled ? (_) => onSave() : null,
      decoration: InputDecoration(
        labelText: label,
        prefixText: r'R$ ',
        fillColor: colors.subtleSurface,
      ),
    );

    final saveIcon = IconButton.filledTonal(
      onPressed: enabled ? onSave : null,
      tooltip: 'Salvar ${spec.displayName}',
      icon: const Icon(Icons.save_outlined, size: 18),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 460) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 132,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: badge,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              SizedBox(width: 220, child: field),
              const SizedBox(width: AppSpacing.sm),
              saveIcon,
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: Alignment.centerLeft, child: badge),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: field),
                const SizedBox(width: AppSpacing.sm),
                saveIcon,
              ],
            ),
          ],
        );
      },
    );
  }
}
