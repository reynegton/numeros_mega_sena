import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/check_result.dart';
import '../../../core/widgets/volante_grid.dart';
import '../view_models/dashboard_view_model.dart';

enum QuickCheckMode { simulate, manual }

/// Modal/sheet do "Modo Ansiedade": permite simular 6 dezenas sem salvar
/// ou registrar um resultado manual provisório antes da API oficial atualizar.
class QuickCheckSheet extends StatefulWidget {
  const QuickCheckSheet({super.key, required this.viewModel});

  final DashboardViewModel viewModel;

  static Future<bool?> show(
    BuildContext context, {
    required DashboardViewModel viewModel,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => QuickCheckSheet(viewModel: viewModel),
    );
  }

  @override
  State<QuickCheckSheet> createState() => _QuickCheckSheetState();
}

class _QuickCheckSheetState extends State<QuickCheckSheet> {
  QuickCheckMode _mode = QuickCheckMode.simulate;
  List<int> _selectedNumbers = const [];
  bool _isSaving = false;
  String? _validationError;

  late final TextEditingController _contestController;
  late final TextEditingController _senaPrizeController;
  late final TextEditingController _quinaPrizeController;
  late final TextEditingController _quadraPrizeController;

  @override
  void initState() {
    super.initState();
    _contestController = TextEditingController(
      text: widget.viewModel.suggestedNextContest.toString(),
    );
    _senaPrizeController = TextEditingController();
    _quinaPrizeController = TextEditingController();
    _quadraPrizeController = TextEditingController();
  }

  @override
  void dispose() {
    _contestController.dispose();
    _senaPrizeController.dispose();
    _quinaPrizeController.dispose();
    _quadraPrizeController.dispose();
    super.dispose();
  }

  double? _parseOptionalCurrency(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var normalized = trimmed.replaceAll(RegExp(r'[^0-9,.-]'), '');
    if (normalized.contains(',') && normalized.contains('.')) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else if (normalized.contains(',')) {
      normalized = normalized.replaceAll(',', '.');
    }
    return double.tryParse(normalized);
  }

  Future<void> _saveManual() async {
    if (_selectedNumbers.length != 6) {
      setState(() {
        _validationError = 'Selecione exatamente 6 dezenas.';
      });
      return;
    }

    final contestNumber = int.tryParse(_contestController.text.trim());
    if (contestNumber == null || contestNumber < 1) {
      setState(() {
        _validationError = 'Informe um número de concurso válido.';
      });
      return;
    }

    final senaPrize = _parseOptionalCurrency(_senaPrizeController.text);
    final quinaPrize = _parseOptionalCurrency(_quinaPrizeController.text);
    final quadraPrize = _parseOptionalCurrency(_quadraPrizeController.text);

    if ((_senaPrizeController.text.trim().isNotEmpty &&
            (senaPrize == null || senaPrize < 0)) ||
        (_quinaPrizeController.text.trim().isNotEmpty &&
            (quinaPrize == null || quinaPrize < 0)) ||
        (_quadraPrizeController.text.trim().isNotEmpty &&
            (quadraPrize == null || quadraPrize < 0))) {
      setState(() {
        _validationError = 'Verifique os valores opcionais de rateio.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _validationError = null;
    });

    try {
      await widget.viewModel.saveManualProvisional(
        contestNumber: contestNumber,
        numbers: _selectedNumbers,
        senaPrize: senaPrize,
        quinaPrize: quinaPrize,
        quadraPrize: quadraPrize,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _validationError = 'Erro ao salvar: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    final simulation =
        _mode == QuickCheckMode.simulate && _selectedNumbers.length == 6
            ? widget.viewModel.simulateNumbers(_selectedNumbers)
            : null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Conferência Rápida / Manual',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<QuickCheckMode>(
                segments: const [
                  ButtonSegment(
                    value: QuickCheckMode.simulate,
                    icon: Icon(Icons.visibility_outlined),
                    label: Text('Testar sem salvar'),
                  ),
                  ButtonSegment(
                    value: QuickCheckMode.manual,
                    icon: Icon(Icons.edit_note_outlined),
                    label: Text('Salvar como Manual / Provisório'),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (selection) {
                  setState(() {
                    _mode = selection.first;
                    _validationError = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              VolanteGrid(
                selectedNumbers: _selectedNumbers.toSet(),
                minSelection: 6,
                maxSelection: 6,
                title: 'Dezenas sorteadas',
                onChanged: (next) {
                  setState(() {
                    _selectedNumbers = next;
                    _validationError = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              if (_validationError != null) ...[
                Text(
                  _validationError!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_mode == QuickCheckMode.simulate) ...[
                if (simulation == null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'Selecione 6 dezenas para testar instantaneamente contra seus bilhetes ativos e favoritos.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else ...[
                  _SimulationResultsSection(simulation: simulation),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    key: const Key('switch_to_manual_button'),
                    onPressed: () {
                      setState(() {
                        _mode = QuickCheckMode.manual;
                        _validationError = null;
                      });
                    },
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Salvar como Manual / Provisório'),
                  ),
                ],
              ] else ...[
                TextFormField(
                  key: const Key('manual_contest_field'),
                  controller: _contestController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Número do concurso',
                    hintText: 'Ex.: 2851',
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ExpansionTile(
                    key: const Key('optional_prize_tile'),
                    title: const Text('Rateio opcional'),
                    subtitle: const Text('Sena, Quina e Quadra'),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('manual_sena_prize_field'),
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
                      TextFormField(
                        key: const Key('manual_quina_prize_field'),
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
                      TextFormField(
                        key: const Key('manual_quadra_prize_field'),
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
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('save_manual_button'),
                  onPressed: _isSaving ? null : _saveManual,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_isSaving ? 'Salvando...' : 'Salvar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SimulationResultsSection extends StatelessWidget {
  const _SimulationResultsSection({required this.simulation});

  final SimulationResult simulation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Resultado da simulação (não salvo)',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Bilhetes ativos (${simulation.tickets.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (simulation.tickets.isEmpty)
          Text(
            'Nenhum bilhete ativo cadastrado.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          for (final ticketResult in simulation.tickets) ...[
            _SimulatedTicketCard(result: ticketResult),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        Text(
          'Favoritos (${simulation.favorites.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        if (simulation.favorites.isEmpty)
          Text(
            'Nenhum jogo favorito cadastrado.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          )
        else
          for (final favoriteResult in simulation.favorites) ...[
            _SimulatedGameRow(result: favoriteResult),
            const SizedBox(height: 6),
          ],
      ],
    );
  }
}

class _SimulatedTicketCard extends StatelessWidget {
  const _SimulatedTicketCard({required this.result});

  final TicketContestCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ticket = result.ticket;
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!
        : 'Bilhete #${ticket.startContest}';
    final maxHits = result.gameResults.fold<int>(
      0,
      (best, game) => game.hitCount > best ? game.hitCount : best,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${ticket.games.length} jogo(s)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            _HitChip(hits: maxHits),
          ],
        ),
      ),
    );
  }
}

class _SimulatedGameRow extends StatelessWidget {
  const _SimulatedGameRow({required this.result});

  final GameCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = result.game.label ?? 'Favorito';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _HitChip(hits: result.hitCount),
          ],
        ),
      ),
    );
  }
}

class _HitChip extends StatelessWidget {
  const _HitChip({required this.hits});

  final int hits;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isWin = hits >= 4;

    final label = switch (hits) {
      6 => 'Sena (6)',
      5 => 'Quina (5)',
      4 => 'Quadra (4)',
      _ => '$hits acerto(s)',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWin
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isWin
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
