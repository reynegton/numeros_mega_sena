import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/bulk_game_parser.dart';
import '../../../../domain/use_cases/prize_calculator.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/volante_grid.dart';
import '../view_models/tickets_view_model.dart';

/// Diálogo para criação ou edição de bilhetes (Volante, Entrada Rápida, Teimosinha e Bolão).
class TicketFormDialog extends StatefulWidget {
  const TicketFormDialog({
    super.key,
    required this.viewModel,
    this.existingTicket,
  });

  final TicketsViewModel viewModel;
  final Ticket? existingTicket;

  /// Abre o diálogo de cadastro/edição de bilhete.
  static Future<Ticket?> show(
    BuildContext context, {
    required TicketsViewModel viewModel,
    Ticket? existingTicket,
  }) {
    return showDialog<Ticket>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TicketFormDialog(
        viewModel: viewModel,
        existingTicket: existingTicket,
      ),
    );
  }

  @override
  State<TicketFormDialog> createState() => _TicketFormDialogState();
}

enum _GameInputTab { volante, bulk }

class _TicketFormDialogState extends State<TicketFormDialog> {
  static const _uuid = Uuid();

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _startContestController;
  late final TextEditingController _contestCountController;
  late final TextEditingController _totalSharesController;
  late final TextEditingController _mySharesController;
  late final TextEditingController _amountPaidController;
  late final TextEditingController _notesController;
  final TextEditingController _bulkController = TextEditingController();

  late bool _isBolao;
  late List<TicketGame> _games;
  late bool _amountPaidManuallyEdited;

  _GameInputTab _activeTab = _GameInputTab.volante;
  List<int> _volanteSelection = const [];
  BulkParseResult _bulkParseResult = BulkParseResult(
    validGames: const [],
    errors: const [],
  );
  String? _gamesError;
  String? _importError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTicket;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _startContestController = TextEditingController(
      text: (existing?.startContest ?? widget.viewModel.suggestedNextContest)
          .toString(),
    );
    _contestCountController = TextEditingController(
      text: (existing?.contestCount ?? 1).toString(),
    );
    _totalSharesController = TextEditingController(
      text: (existing?.totalShares ?? 2).toString(),
    );
    _mySharesController = TextEditingController(
      text: (existing?.myShares ?? 1).toString(),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');

    _isBolao = existing?.isBolao ?? false;
    _games = existing == null ? [] : List<TicketGame>.from(existing.games);
    _amountPaidManuallyEdited = existing != null;

    final initialAmount = existing?.amountPaid ?? _computeTheoreticalCost();
    _amountPaidController = TextEditingController(
      text: _formatEditableAmount(initialAmount),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _startContestController.dispose();
    _contestCountController.dispose();
    _totalSharesController.dispose();
    _mySharesController.dispose();
    _amountPaidController.dispose();
    _notesController.dispose();
    _bulkController.dispose();
    super.dispose();
  }

  int get _parsedContestCount {
    final parsed = int.tryParse(_contestCountController.text.trim());
    if (parsed == null || parsed < 1) return 1;
    return parsed;
  }

  double _computeTheoreticalCost() {
    return widget.viewModel.calculateTheoreticalCost(
      _games.map((game) => game.numbers.length).toList(growable: false),
      _parsedContestCount,
    );
  }

  String _formatEditableAmount(double value) {
    return value.toStringAsFixed(2).replaceAll('.', ',');
  }

  double? _parseAmount(String raw) {
    final normalized = raw.trim().replaceAll('R\$', '').replaceAll(' ', '');
    if (normalized.isEmpty) return null;

    String numeric;
    if (normalized.contains(',') && normalized.contains('.')) {
      numeric = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else if (normalized.contains(',')) {
      numeric = normalized.replaceAll(',', '.');
    } else {
      numeric = normalized;
    }

    final parsed = double.tryParse(numeric);
    if (parsed == null || parsed.isNaN || !parsed.isFinite) return null;
    return parsed;
  }

  void _syncAmountPaidIfAuto() {
    if (_amountPaidManuallyEdited) return;
    final theoretical = _computeTheoreticalCost();
    _amountPaidController.text = _formatEditableAmount(theoretical);
  }

  void _applyTeimosinhaPreset(int count) {
    setState(() {
      _contestCountController.text = count.toString();
      _syncAmountPaidIfAuto();
    });
  }

  void _addVolanteGame() {
    if (_volanteSelection.length < PrizeCalculator.minNumbers ||
        _volanteSelection.length > PrizeCalculator.maxNumbers) {
      return;
    }

    setState(() {
      _games.add(
        TicketGame(
          id: _uuid.v4(),
          numbers: _volanteSelection,
        ),
      );
      _volanteSelection = const [];
      _gamesError = null;
      _syncAmountPaidIfAuto();
    });
  }

  void _onBulkTextChanged(String text) {
    setState(() {
      _importError = null;
      _bulkParseResult = widget.viewModel.parseBulkText(text);
    });
  }

  void _addValidBulkGames() {
    if (_bulkParseResult.validGames.isEmpty) return;

    setState(() {
      for (final parsed in _bulkParseResult.validGames) {
        _games.add(
          TicketGame(
            id: _uuid.v4(),
            numbers: parsed.numbers,
            label: parsed.label,
          ),
        );
      }
      _bulkController.clear();
      _bulkParseResult = BulkParseResult(
        validGames: const [],
        errors: const [],
      );
      _gamesError = null;
      _syncAmountPaidIfAuto();
    });
  }

  Future<void> _importFile() async {
    setState(() => _importError = null);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['txt', 'csv'],
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final content = utf8.decode(bytes, allowMalformed: true);
      if (!mounted) return;

      setState(() {
        _bulkController.text = content;
        _bulkParseResult = widget.viewModel.parseBulkText(content);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _importError = 'Erro ao importar arquivo: $error';
      });
    }
  }

  void _removeGame(int index) {
    setState(() {
      _games.removeAt(index);
      _syncAmountPaidIfAuto();
    });
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (_games.isEmpty) {
      setState(() {
        _gamesError = 'Adicione ao menos um jogo ao bilhete.';
      });
      return;
    }
    if (!formValid) return;

    final startContest = int.parse(_startContestController.text.trim());
    final contestCount = int.parse(_contestCountController.text.trim());
    final totalShares = _isBolao
        ? int.parse(_totalSharesController.text.trim())
        : 1;
    final myShares = _isBolao
        ? int.parse(_mySharesController.text.trim())
        : 1;
    final amountPaid = _parseAmount(_amountPaidController.text) ?? 0.0;

    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();
    final existing = widget.existingTicket;

    final ticket = Ticket(
      id: existing?.id ?? _uuid.v4(),
      title: title.isEmpty ? null : title,
      startContest: startContest,
      contestCount: contestCount,
      games: _games,
      isBolao: _isBolao,
      totalShares: totalShares,
      myShares: myShares,
      amountPaid: amountPaid,
      createdAt: existing?.createdAt ?? DateTime.now(),
      notes: notes.isEmpty ? null : notes,
    );

    setState(() => _isSaving = true);
    try {
      await widget.viewModel.saveTicket(ticket);
      if (!mounted) return;
      Navigator.of(context).pop(ticket);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEditing = widget.existingTicket != null;
    final theoreticalCost = _computeTheoreticalCost();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 860),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar Bilhete' : 'Novo Bilhete',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Fechar',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Título (opcional)',
                          hintText: 'Ex.: Bolão da Firma',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _startContestController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Concurso inicial',
                              ),
                              validator: (value) {
                                final parsed = int.tryParse(
                                  value?.trim() ?? '',
                                );
                                if (parsed == null || parsed < 1) {
                                  return 'Informe um concurso >= 1.';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _contestCountController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Qtd. concursos',
                              ),
                              onChanged: (_) => setState(_syncAmountPaidIfAuto),
                              validator: (value) {
                                final parsed = int.tryParse(
                                  value?.trim() ?? '',
                                );
                                if (parsed == null || parsed < 1) {
                                  return 'Informe >= 1.';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Teimosinha',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            label: const Text('1 (Avulso)'),
                            selected: _parsedContestCount == 1,
                            onSelected: (_) => _applyTeimosinhaPreset(1),
                          ),
                          for (final preset
                              in PrizeCalculator.teimosinhaPresets)
                            ChoiceChip(
                              label: Text('$preset'),
                              selected: _parsedContestCount == preset,
                              onSelected: (_) => _applyTeimosinhaPreset(preset),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Bolão'),
                        subtitle: const Text(
                          'Dividir prêmio proporcionalmente às suas cotas',
                        ),
                        value: _isBolao,
                        onChanged: (value) => setState(() => _isBolao = value),
                      ),
                      if (_isBolao) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _totalSharesController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Total de cotas',
                                ),
                                validator: (value) {
                                  if (!_isBolao) return null;
                                  final parsed = int.tryParse(
                                    value?.trim() ?? '',
                                  );
                                  if (parsed == null || parsed < 1) {
                                    return 'Informe >= 1.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _mySharesController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Minhas cotas',
                                ),
                                validator: (value) {
                                  if (!_isBolao) return null;
                                  final myShares = int.tryParse(
                                    value?.trim() ?? '',
                                  );
                                  final totalShares = int.tryParse(
                                    _totalSharesController.text.trim(),
                                  );
                                  if (myShares == null || myShares < 1) {
                                    return 'Informe >= 1.';
                                  }
                                  if (totalShares != null &&
                                      myShares > totalShares) {
                                    return 'Máx. $totalShares.';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _amountPaidController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Valor pago (R\$)',
                          helperText:
                              'Custo teórico: ${BrlFormatter.formatCurrency(theoreticalCost)}',
                          suffixIcon: _amountPaidManuallyEdited
                              ? TextButton(
                                  onPressed: () => setState(() {
                                    _amountPaidManuallyEdited = false;
                                    _syncAmountPaidIfAuto();
                                  }),
                                  child: const Text('Usar teórico'),
                                )
                              : null,
                        ),
                        onChanged: (_) {
                          if (!_amountPaidManuallyEdited) {
                            setState(() => _amountPaidManuallyEdited = true);
                          }
                        },
                        validator: (value) {
                          final parsed = _parseAmount(value ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Informe um valor válido (>= 0).';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Observações (opcional)',
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Adicionar jogos',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<_GameInputTab>(
                        segments: const [
                          ButtonSegment(
                            value: _GameInputTab.volante,
                            icon: Icon(Icons.grid_view),
                            label: Text('Volante'),
                          ),
                          ButtonSegment(
                            value: _GameInputTab.bulk,
                            icon: Icon(Icons.playlist_add),
                            label: Text('Entrada Rápida'),
                          ),
                        ],
                        selected: {_activeTab},
                        onSelectionChanged: (selection) {
                          setState(() => _activeTab = selection.first);
                        },
                      ),
                      const SizedBox(height: 14),
                      if (_activeTab == _GameInputTab.volante) ...[
                        VolanteGrid(
                          selectedNumbers: _volanteSelection.toSet(),
                          minSelection: PrizeCalculator.minNumbers,
                          maxSelection: PrizeCalculator.maxNumbers,
                          onChanged: (next) =>
                              setState(() => _volanteSelection = next),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed:
                                _volanteSelection.length >=
                                    PrizeCalculator.minNumbers
                                ? _addVolanteGame
                                : null,
                            icon: const Icon(Icons.add),
                            label: const Text('Adicionar jogo'),
                          ),
                        ),
                      ] else ...[
                        TextField(
                          controller: _bulkController,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Cole seus jogos (um por linha)',
                            hintText:
                                'Ex.:\n01 05 12 23 34 45\nJogo B: 02, 04, 06, 08, 10, 12',
                            alignLabelWithHint: true,
                          ),
                          onChanged: _onBulkTextChanged,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _importFile,
                              icon: const Icon(Icons.upload_file),
                              label: const Text('Importar .txt/.csv'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _bulkParseResult.validGames.isNotEmpty
                                  ? _addValidBulkGames
                                  : null,
                              icon: const Icon(Icons.playlist_add_check),
                              label: Text(
                                _bulkParseResult.validGames.isEmpty
                                    ? 'Adicionar jogos válidos'
                                    : 'Adicionar jogos válidos (${_bulkParseResult.validGames.length})',
                              ),
                            ),
                          ],
                        ),
                        if (_importError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _importError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                        if (_bulkParseResult.hasErrors) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer.withValues(
                                alpha: 0.45,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.error.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Erros encontrados (${_bulkParseResult.errors.length})',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                for (final err in _bulkParseResult.errors)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      'Linha ${err.lineNumber}: ${err.message}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onErrorContainer,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            'Jogos do bilhete (${_games.length})',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (_gamesError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _gamesError!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (_games.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Text(
                            'Nenhum jogo adicionado ainda.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < _games.length; i++)
                              Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  dense: true,
                                  title: Text(
                                    BrlFormatter.formatNumbers(
                                      _games[i].numbers,
                                    ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  subtitle: Text(
                                    [
                                      if (_games[i].label != null &&
                                          _games[i].label!.isNotEmpty)
                                        _games[i].label!,
                                      '${_games[i].numbers.length} dezenas',
                                    ].join(' • '),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    tooltip: 'Remover jogo',
                                    onPressed: () => _removeGame(i),
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    child: Text(isEditing ? 'Salvar alterações' : 'Salvar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
