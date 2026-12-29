import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/draw_result.dart';
import '../../../core/widgets/divergence_alert_banner.dart';
import '../view_models/draws_view_model.dart';
import 'manual_draw_dialog.dart';
import 'widgets/draw_card.dart';
import 'widgets/draws_feedback_widgets.dart';

/// Tela de histórico de sorteios, sincronização oficial e cadastro manual provisório.
class DrawsView extends StatefulWidget {
  const DrawsView({super.key, required this.viewModel});

  final DrawsViewModel viewModel;

  @override
  State<DrawsView> createState() => _DrawsViewState();
}

class _DrawsViewState extends State<DrawsView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.viewModel.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openManualDialog({DrawResult? initialDraw}) async {
    final result = await showDialog<DrawResult>(
      context: context,
      builder: (_) => ManualDrawDialog(
        suggestedContestNumber: widget.viewModel.suggestedNextContest,
        initialDraw: initialDraw,
      ),
    );
    if (result == null) return;
    await widget.viewModel.saveManualDraw(result);
  }

  Future<void> _openSyncContestDialog() async {
    final controller = TextEditingController();
    final contestNumber = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        void submit(String raw) {
          final parsed = int.tryParse(raw.trim());
          if (parsed != null && parsed >= 1) {
            Navigator.of(dialogContext).pop(parsed);
          }
        }

        return AlertDialog(
          title: const Text('Buscar concurso específico'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Número do concurso',
              hintText: 'Ex.: 2850',
            ),
            onSubmitted: submit,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => submit(controller.text),
              child: const Text('Buscar'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (contestNumber != null) await widget.viewModel.syncContest(contestNumber);
  }

  Future<void> _confirmDeleteManual(DrawResult draw) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir sorteio manual'),
        content: Text('Deseja excluir o concurso manual #${draw.contestNumber}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.viewModel.deleteManualDraw(draw.contestNumber);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final draws = viewModel.filteredDraws;
        final outcome = viewModel.lastSyncOutcome;
        final hasDivergence = outcome != null &&
            outcome.replacedManualDraw &&
            (outcome.diff?.hasDivergence ?? false);

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Sorteios',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${viewModel.draws.length} concurso(s) salvo(s) localmente',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: viewModel.setSearchQuery,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Pesquisar por concurso ou data (dd/MM/aaaa)',
                  suffixIcon: viewModel.searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpar busca',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();
                            viewModel.setSearchQuery('');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: viewModel.isBusy ? null : viewModel.syncLatest,
                    icon: const Icon(Icons.sync, size: 18),
                    label: const Text('Sincronizar último'),
                  ),
                  OutlinedButton.icon(
                    onPressed: viewModel.isBusy ? null : _openSyncContestDialog,
                    icon: const Icon(Icons.manage_search, size: 18),
                    label: const Text('Buscar concurso específico'),
                  ),
                  OutlinedButton.icon(
                    onPressed: viewModel.isBusy ? null : viewModel.syncFullHistory,
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Baixar histórico completo'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: viewModel.isBusy ? null : _openManualDialog,
                    icon: const Icon(Icons.edit_note, size: 18),
                    label: const Text('Novo Manual / Provisório'),
                  ),
                ],
              ),
              if (viewModel.isBusy) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (hasDivergence) ...[
                const SizedBox(height: 12),
                DivergenceAlertBanner(
                  outcome: outcome,
                  onDismiss: viewModel.clearMessages,
                  compact: true,
                ),
              ] else if (viewModel.errorMessage != null ||
                  viewModel.statusMessage != null) ...[
                const SizedBox(height: 12),
                DrawsFeedbackBanner(
                  message: (viewModel.errorMessage ?? viewModel.statusMessage)!,
                  isError: viewModel.errorMessage != null,
                  onDismiss: viewModel.clearMessages,
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: draws.isEmpty
                    ? EmptyDrawsState(
                        hasSearch: viewModel.searchQuery.trim().isNotEmpty,
                        onCreateManual: _openManualDialog,
                      )
                    : ListView.separated(
                        itemCount: draws.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final draw = draws[index];
                          return DrawCard(
                            draw: draw,
                            onEditManual: draw.isProvisionalManual
                                ? () => _openManualDialog(initialDraw: draw)
                                : null,
                            onDeleteManual: draw.isProvisionalManual
                                ? () => _confirmDeleteManual(draw)
                                : null,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
