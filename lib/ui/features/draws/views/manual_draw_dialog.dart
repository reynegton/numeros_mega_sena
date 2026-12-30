import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/volante_grid.dart';

/// Diálogo para cadastrar ou editar um resultado manual provisório.
class ManualDrawDialog extends StatefulWidget {
  const ManualDrawDialog({
    super.key,
    this.suggestedContestNumber,
    this.initialDraw,
    this.gameType = LotteryGameType.megaSena,
  });

  final int? suggestedContestNumber;
  final DrawResult? initialDraw;
  final LotteryGameType gameType;

  @override
  State<ManualDrawDialog> createState() => _ManualDrawDialogState();
}

class _ManualDrawDialogState extends State<ManualDrawDialog> {
  late final TextEditingController _contestController;
  late final TextEditingController _dateController;
  late final TextEditingController _senaPrizeController;
  late final TextEditingController _quinaPrizeController;
  late final TextEditingController _quadraPrizeController;
  final Map<int, TextEditingController> _dynamicTierControllers = {};

  late Set<int> _selectedNumbers;
  late Set<int> _secondaryNumbers;
  DateTime? _selectedDate;
  String? _validationError;

  bool get _isEditing => widget.initialDraw != null;
  LotteryGameType get _effectiveGameType =>
      widget.initialDraw?.gameType ?? widget.gameType;
  LotterySpec get _spec => _effectiveGameType.spec;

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

    if (_effectiveGameType != LotteryGameType.megaSena) {
      final initialByTier = {
        for (final tier in initial?.effectivePrizeTiers ?? const <PrizeTierResult>[])
          tier.tier: tier,
      };
      for (final tier in _spec.prizeTiers) {
        final existingPrize = initialByTier[tier.tier]?.prize;
        _dynamicTierControllers[tier.tier] = TextEditingController(
          text: existingPrize == null ? '' : _formatDecimal(existingPrize),
        );
      }
    }

    _selectedNumbers = Set<int>.from(initial?.numbers ?? const <int>[]);
    _secondaryNumbers = Set<int>.from(
      initial?.secondaryNumbers ?? const <int>[],
    );
  }

  @override
  void dispose() {
    _contestController.dispose();
    _dateController.dispose();
    _senaPrizeController.dispose();
    _quinaPrizeController.dispose();
    _quadraPrizeController.dispose();
    for (final controller in _dynamicTierControllers.values) {
      controller.dispose();
    }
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
    if (picked == null || !mounted) return;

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

    if (_selectedNumbers.length != _spec.drawnCount) {
      setState(() {
        _validationError =
            'Selecione exatamente ${_spec.drawnCount} dezenas no volante.';
      });
      return;
    }

    if (_spec.hasSecondaryDraw &&
        _secondaryNumbers.isNotEmpty &&
        _secondaryNumbers.length != _spec.drawnCount) {
      setState(() {
        _validationError =
            'Selecione exatamente ${_spec.drawnCount} dezenas no 2º sorteio (ou deixe vazio).';
      });
      return;
    }

    DateTime? drawDate;
    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;
    List<PrizeTierResult>? dynamicPrizeTiers;

    try {
      drawDate = _parseDate(_dateController.text);
      if (_effectiveGameType == LotteryGameType.megaSena) {
        senaPrize = _parseOptionalCurrency(_senaPrizeController.text, 'Sena');
        quinaPrize = _parseOptionalCurrency(_quinaPrizeController.text, 'Quina');
        quadraPrize = _parseOptionalCurrency(
          _quadraPrizeController.text,
          'Quadra',
        );
      } else {
        final parsedTiers = <PrizeTierResult>[];
        for (final tier in _spec.prizeTiers) {
          final controller = _dynamicTierControllers[tier.tier];
          if (controller == null) continue;
          final parsed = _parseOptionalCurrency(controller.text, tier.label);
          if (parsed != null) {
            parsedTiers.add(
              PrizeTierResult(
                tier: tier.tier,
                hitCount: tier.hitCount,
                label: tier.label,
                prize: parsed,
              ),
            );
          }
        }
        if (parsedTiers.isNotEmpty) {
          dynamicPrizeTiers = parsedTiers;
        }
      }
    } on FormatException catch (error) {
      setState(() => _validationError = error.message);
      return;
    }

    final result = DrawResult.manualProvisional(
      contestNumber: contestNumber,
      gameType: _effectiveGameType,
      numbers: _selectedNumbers.toList()..sort(),
      secondaryNumbers:
          _spec.hasSecondaryDraw &&
              _secondaryNumbers.length == _spec.drawnCount
          ? (_secondaryNumbers.toList()..sort())
          : null,
      drawDate: drawDate,
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
      prizeTiers: dynamicPrizeTiers,
      secondaryPrizeTiers: _spec.hasSecondaryDraw
          ? widget.initialDraw?.secondaryPrizeTiers
          : null,
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final initiallyHasPrizes = widget.initialDraw?.hasPrizeBreakdown ?? false;

    final contestField = TextField(
      controller: _contestController,
      enabled: !_isEditing,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'Número do concurso',
      ),
    );

    final dateField = TextField(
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
    );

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
              Align(
                alignment: Alignment.centerLeft,
                child: LotteryModalityBadge(
                  gameType: _effectiveGameType,
                  useFullName: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth < 380) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        contestField,
                        const SizedBox(height: AppSpacing.md),
                        dateField,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: contestField),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: dateField),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              VolanteGrid(
                gameType: _effectiveGameType,
                title: _spec.hasSecondaryDraw
                    ? '1º sorteio: selecione ${_spec.drawnCount} dezenas'
                    : 'Selecione exatamente ${_spec.drawnCount} dezenas',
                selectedNumbers: _selectedNumbers,
                minSelection: _spec.drawnCount,
                maxSelection: _spec.drawnCount,
                onChanged: (next) {
                  setState(() {
                    _selectedNumbers = next.toSet();
                    _validationError = null;
                  });
                },
              ),
              if (_spec.hasSecondaryDraw) ...[
                const SizedBox(height: AppSpacing.lg),
                VolanteGrid(
                  key: const Key('manual_draw_secondary_volante'),
                  gameType: _effectiveGameType,
                  title:
                      '2º sorteio: selecione ${_spec.drawnCount} dezenas (opcional)',
                  selectedNumbers: _secondaryNumbers,
                  minSelection: _spec.drawnCount,
                  maxSelection: _spec.drawnCount,
                  onChanged: (next) {
                    setState(() {
                      _secondaryNumbers = next.toSet();
                      _validationError = null;
                    });
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Material(
                color: colors.subtleSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: BorderSide(color: colors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: initiallyHasPrizes,
                  shape: const Border(),
                  collapsedShape: const Border(),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  title: Text(
                    _effectiveGameType == LotteryGameType.megaSena
                        ? 'Rateios opcionais (Sena, Quina, Quadra)'
                        : 'Rateios opcionais (${_spec.prizeTiers.map((t) => t.label).join(', ')})',
                    style: theme.textTheme.titleSmall,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  children: _effectiveGameType == LotteryGameType.megaSena
                      ? [
                          TextField(
                            controller: _senaPrizeController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Prêmio Sena (R\$)',
                              hintText: 'Ex.: 15000000,00',
                              filled: true,
                              fillColor: colors.card,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          TextField(
                            controller: _quinaPrizeController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Prêmio Quina (R\$)',
                              hintText: 'Ex.: 45000,00',
                              filled: true,
                              fillColor: colors.card,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm + 2),
                          TextField(
                            controller: _quadraPrizeController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Prêmio Quadra (R\$)',
                              hintText: 'Ex.: 950,00',
                              filled: true,
                              fillColor: colors.card,
                            ),
                          ),
                        ]
                      : [
                          for (var i = 0; i < _spec.prizeTiers.length; i++) ...[
                            if (i > 0) const SizedBox(height: AppSpacing.sm + 2),
                            TextField(
                              controller:
                                  _dynamicTierControllers[_spec.prizeTiers[i].tier],
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText:
                                    'Prêmio ${_spec.prizeTiers[i].label} (R\$)',
                                filled: true,
                                fillColor: colors.card,
                              ),
                            ),
                          ],
                        ],
                ),
              ),
              if (_validationError != null) ...[
                const SizedBox(height: AppSpacing.sm),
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
