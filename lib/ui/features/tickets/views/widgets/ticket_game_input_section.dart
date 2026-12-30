import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/lottery_game_type.dart';
import '../../../../../domain/use_cases/bulk_game_parser.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_banner.dart';
import '../../../../core/widgets/volante_grid.dart';

enum _GameInputTab { volante, bulk }

/// Seção de entrada de jogos por volante ou entrada rápida em lote (com importação).
class TicketGameInputSection extends StatefulWidget {
  const TicketGameInputSection({
    super.key,
    this.gameType = LotteryGameType.megaSena,
    required this.bulkController,
    required this.bulkParseResult,
    required this.importError,
    required this.onAddVolanteGame,
    required this.onBulkTextChanged,
    required this.onImportFile,
    required this.onAddValidBulkGames,
  });

  final LotteryGameType gameType;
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

  @override
  void didUpdateWidget(covariant TicketGameInputSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gameType != widget.gameType && _volanteSelection.isNotEmpty) {
      _volanteSelection = const [];
    }
  }

  void _handleAddVolante() {
    final spec = widget.gameType.spec;
    if (!spec.isValidBetSize(_volanteSelection.length)) {
      return;
    }
    widget.onAddVolanteGame(_volanteSelection);
    setState(() => _volanteSelection = const []);
  }

  String _bulkHintFor(LotteryGameType gameType) {
    return switch (gameType) {
      LotteryGameType.megaSena =>
        'Ex.:\n01 05 12 23 34 45\nJogo B: 02, 04, 06, 08, 10, 12',
      LotteryGameType.lotofacil =>
        'Ex.:\n01 02 03 04 05 06 07 08 09 10 11 12 13 14 15',
      LotteryGameType.quina =>
        'Ex.:\n05 12 23 44 78\nJogo B: 01, 10, 20, 30, 80',
      LotteryGameType.lotomania =>
        'Cole 50 dezenas por linha (00 a 99)',
      LotteryGameType.duplaSena =>
        'Ex.:\n01 05 12 23 34 45\nJogo B: 02, 04, 06, 08, 10, 50',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final bulkParseResult = widget.bulkParseResult;
    final spec = widget.gameType.spec;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Adicionar jogos',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<_GameInputTab>(
            segments: const [
              ButtonSegment(
                value: _GameInputTab.volante,
                icon: Icon(Icons.grid_view),
                label: Text(
                  'Volante',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment(
                value: _GameInputTab.bulk,
                icon: Icon(Icons.playlist_add),
                label: Text(
                  'Entrada Rápida',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {_activeTab},
            onSelectionChanged: (selection) {
              setState(() => _activeTab = selection.first);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          if (_activeTab == _GameInputTab.volante) ...[
            VolanteGrid(
              gameType: widget.gameType,
              selectedNumbers: _volanteSelection.toSet(),
              minSelection: spec.minBetNumbers,
              maxSelection: spec.maxBetNumbers,
              onChanged: (next) => setState(() => _volanteSelection = next),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: spec.isValidBetSize(_volanteSelection.length)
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
              decoration: InputDecoration(
                fillColor: colors.card,
                labelText: 'Cole seus jogos (um por linha)',
                hintText: _bulkHintFor(widget.gameType),
                alignLabelWithHint: true,
              ),
              onChanged: widget.onBulkTextChanged,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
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
              const SizedBox(height: AppSpacing.md),
              AppBanner(
                tone: AppBannerTone.error,
                message: widget.importError!,
              ),
            ],
            if (bulkParseResult.hasErrors) ...[
              const SizedBox(height: AppSpacing.md),
              AppBanner(
                tone: AppBannerTone.error,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Erros encontrados (${bulkParseResult.errors.length})',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + 2),
                    for (final err in bulkParseResult.errors)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Text(
                          'Linha ${err.lineNumber}: ${err.message}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
