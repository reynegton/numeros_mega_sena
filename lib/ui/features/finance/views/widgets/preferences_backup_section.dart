import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/file_picker_service.dart';
import '../../../../core/theme/app_tokens.dart';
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
  late final TextEditingController _priceController;
  double? _lastSyncedPrice;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController();
    _syncPriceField(widget.viewModel.simpleBetPrice);
  }

  @override
  void didUpdateWidget(covariant PreferencesBackupSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.viewModel != oldWidget.viewModel) {
      _lastSyncedPrice = null;
      _syncPriceField(widget.viewModel.simpleBetPrice);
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

  Future<void> _handleSavePrice() async {
    final normalized = _priceController.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      widget.viewModel.setErrorMessage('Informe um valor numérico válido.');
      return;
    }
    await widget.viewModel.updateSimpleBetPrice(parsed);
    if (!mounted) return;
    _lastSyncedPrice = widget.viewModel.simpleBetPrice;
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
      _syncPriceField(widget.viewModel.simpleBetPrice);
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
        _syncPriceField(viewModel.simpleBetPrice);
        final theme = Theme.of(context);
        final colors = AppColors.of(context);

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
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final field = TextField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: const TextStyle(
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            labelText: 'Valor da aposta simples (6)',
                            prefixText: r'R$ ',
                            fillColor: colors.subtleSurface,
                          ),
                        );
                        final saveButton = FilledButton.tonalIcon(
                          onPressed: _handleSavePrice,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Salvar valor'),
                        );

                        if (constraints.maxWidth >= 460) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(width: 220, child: field),
                              const SizedBox(width: AppSpacing.md),
                              saveButton,
                            ],
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            field,
                            const SizedBox(height: AppSpacing.sm),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: saveButton,
                            ),
                          ],
                        );
                      },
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
