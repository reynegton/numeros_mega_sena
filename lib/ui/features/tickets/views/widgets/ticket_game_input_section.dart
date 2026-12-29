import 'package:material_ui/material_ui.dart';

import '../../../../../domain/use_cases/bulk_game_parser.dart';
import '../../../../../domain/use_cases/prize_calculator.dart';
import '../../../../core/widgets/volante_grid.dart';

enum _GameInputTab { volante, bulk }

/// Seção de entrada de jogos por volante ou entrada rápida em lote (com importação).
class TicketGameInputSection extends StatefulWidget {
  const TicketGameInputSection({
    super.key,
    required this.bulkController,
    required this.bulkParseResult,
    required this.importError,
    required this.onAddVolanteGame,
    required this.onBulkTextChanged,
    required this.onImportFile,
    required this.onAddValidBulkGames,
  });

  final TextEditingController bulkController;
  final BulkParseResult bulkParseResult;
  final String? importError;
  final ValueChanged<List<int>> onAddVolanteGame;
  final ValueChanged<String> onBulkTextChanged;
  final VoidCallback onImportFile;
  final VoidCallback onAddValidBulkGames;

  @override
  State<TicketGameInputSection> createState() => _TicketGameInputSectionState();
}

class _TicketGameInputSectionState extends State<TicketGameInputSection> {
  _GameInputTab _activeTab = _GameInputTab.volante;
  List<int> _volanteSelection = const [];

  void _handleAddVolante() {
    if (_volanteSelection.length < PrizeCalculator.minNumbers ||
        _volanteSelection.length > PrizeCalculator.maxNumbers) {
      return;
    }
    widget.onAddVolanteGame(_volanteSelection);
    setState(() => _volanteSelection = const []);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bulkParseResult = widget.bulkParseResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            onChanged: (next) => setState(() => _volanteSelection = next),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: _volanteSelection.length >= PrizeCalculator.minNumbers
                  ? _handleAddVolante
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Adicionar jogo'),
            ),
          ),
        ] else ...[
          TextField(
            controller: widget.bulkController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Cole seus jogos (um por linha)',
              hintText:
                  'Ex.:\n01 05 12 23 34 45\nJogo B: 02, 04, 06, 08, 10, 12',
              alignLabelWithHint: true,
            ),
            onChanged: widget.onBulkTextChanged,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: widget.onImportFile,
                icon: const Icon(Icons.upload_file),
                label: const Text('Importar .txt/.csv'),
              ),
              FilledButton.tonalIcon(
                onPressed: bulkParseResult.validGames.isNotEmpty
                    ? widget.onAddValidBulkGames
                    : null,
                icon: const Icon(Icons.playlist_add_check),
                label: Text(
                  bulkParseResult.validGames.isEmpty
                      ? 'Adicionar jogos válidos'
                      : 'Adicionar jogos válidos (${bulkParseResult.validGames.length})',
                ),
              ),
            ],
          ),
          if (widget.importError != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.importError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
          if (bulkParseResult.hasErrors) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Erros encontrados (${bulkParseResult.errors.length})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final err in bulkParseResult.errors)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Linha ${err.lineNumber}: ${err.message}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
