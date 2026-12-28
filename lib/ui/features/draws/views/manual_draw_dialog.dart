import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/draw_result.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/volante_grid.dart';

/// Diálogo para cadastrar ou editar um resultado manual provisório.
class ManualDrawDialog extends StatefulWidget {
  const ManualDrawDialog({
    super.key,
    this.suggestedContestNumber,
    this.initialDraw,
  });

  final int? suggestedContestNumber;
  final DrawResult? initialDraw;

  @override
  State<ManualDrawDialog> createState() => _ManualDrawDialogState();
}

class _ManualDrawDialogState extends State<ManualDrawDialog> {
  late final TextEditingController _contestController;
  late final TextEditingController _dateController;
  late final TextEditingController _senaPrizeController;
  late final TextEditingController _quinaPrizeController;
  late final TextEditingController _quadraPrizeController;

  late Set<int> _selectedNumbers;
  DateTime? _selectedDate;
  String? _validationError;

  bool get _isEditing => widget.initialDraw != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDraw;
    final defaultContest =
        initial?.contestNumber ?? widget.suggestedContestNumber ?? 1;

    _contestController = TextEditingController(text: defaultContest.toString());
    _selectedDate = initial?.drawDate;
    _dateController = TextEditingController(
      text: initial?.drawDate == null
          ? ''
          : BrlFormatter.formatDate(initial!.drawDate),
    );
    _senaPrizeController = TextEditingController(
      text: initial?.senaPrize == null ? '' : _formatDecimal(initial!.senaPrize!),
    );
    _quinaPrizeController = TextEditingController(
      text:
          initial?.quinaPrize == null ? '' : _formatDecimal(initial!.quinaPrize!),
    );
    _quadraPrizeController = TextEditingController(
      text: initial?.quadraPrize == null
          ? ''
          : _formatDecimal(initial!.quadraPrize!),
    );
    _selectedNumbers = Set<int>.from(initial?.numbers ?? const <int>[]);
  }

  @override
  void dispose() {
    _contestController.dispose();
    _dateController.dispose();
    _senaPrizeController.dispose();
    _quinaPrizeController.dispose();
    _quadraPrizeController.dispose();
    super.dispose();
  }

  String _formatDecimal(double value) =>
      value.toStringAsFixed(2).replaceAll('.', ',');

  DateTime? _parseDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final parts = trimmed.split('/');
    if (parts.length != 3) {
      throw const FormatException('Use o formato dd/MM/aaaa.');
    }

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null || year < 1996) {
      throw const FormatException('Data inválida.');
    }

    final parsed = DateTime(year, month, day);
    if (parsed.day != day || parsed.month != month || parsed.year != year) {
      throw const FormatException('Data inexistente.');
    }
    return parsed;
  }

  double? _parseOptionalCurrency(String raw, String fieldLabel) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var normalized = trimmed.replaceAll(RegExp(r'[R$\s]'), '');
    if (normalized.contains(',') && normalized.contains('.')) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else if (normalized.contains(',')) {
      normalized = normalized.replaceAll(',', '.');
    }

    final value = double.tryParse(normalized);
    if (value == null || value.isNaN || !value.isFinite || value < 0) {
      throw FormatException('Valor inválido para $fieldLabel.');
    }
    return value;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(1996, 3, 11),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null) return;

    setState(() {
      _selectedDate = picked;
      _dateController.text = BrlFormatter.formatDate(picked);
      _validationError = null;
    });
  }

  void _submit() {
    final contestNumber = int.tryParse(_contestController.text.trim());
    if (contestNumber == null || contestNumber < 1) {
      setState(() {
        _validationError = 'Informe um número de concurso válido (>= 1).';
      });
      return;
    }

    if (_selectedNumbers.length != 6) {
      setState(() {
        _validationError = 'Selecione exatamente 6 dezenas no volante.';
      });
      return;
    }

    DateTime? drawDate;
    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;

    try {
      drawDate = _parseDate(_dateController.text);
      senaPrize = _parseOptionalCurrency(_senaPrizeController.text, 'Sena');
      quinaPrize = _parseOptionalCurrency(_quinaPrizeController.text, 'Quina');
      quadraPrize = _parseOptionalCurrency(
        _quadraPrizeController.text,
        'Quadra',
      );
    } on FormatException catch (error) {
      setState(() => _validationError = error.message);
      return;
    }

    final result = DrawResult.manualProvisional(
      contestNumber: contestNumber,
      numbers: _selectedNumbers.toList()..sort(),
      drawDate: drawDate,
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initiallyHasPrizes = widget.initialDraw?.hasPrizeBreakdown ?? false;

    return AlertDialog(
      title: Text(
        _isEditing
            ? 'Editar sorteio manual #${widget.initialDraw!.contestNumber}'
            : 'Novo Manual / Provisório',
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _contestController,
                      enabled: !_isEditing,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Número do concurso',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _dateController,
                      decoration: InputDecoration(
                        labelText: 'Data (opcional)',
                        hintText: 'dd/MM/aaaa',
                        suffixIcon: IconButton(
                          tooltip: 'Selecionar data',
                          icon: const Icon(Icons.calendar_today_outlined),
                          onPressed: _pickDate,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              VolanteGrid(
                title: 'Selecione exatamente 6 dezenas',
                selectedNumbers: _selectedNumbers,
                minSelection: 6,
                maxSelection: 6,
                onChanged: (next) {
                  setState(() {
                    _selectedNumbers = next.toSet();
                    _validationError = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              ExpansionTile(
                initiallyExpanded: initiallyHasPrizes,
                tilePadding: EdgeInsets.zero,
                title: const Text('Rateios opcionais (Sena, Quina, Quadra)'),
                childrenPadding: const EdgeInsets.only(top: 8, bottom: 8),
                children: [
                  TextField(
                    controller: _senaPrizeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prêmio Sena (R\$)',
                      hintText: 'Ex.: 15000000,00',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _quinaPrizeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prêmio Quina (R\$)',
                      hintText: 'Ex.: 45000,00',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _quadraPrizeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Prêmio Quadra (R\$)',
                      hintText: 'Ex.: 950,00',
                    ),
                  ),
                ],
              ),
              if (_validationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _validationError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
