import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/number_ball.dart';
import '../view_models/draws_view_model.dart';
import 'manual_draw_dialog.dart';

/// Tela de histórico de sorteios, sincronização oficial e cadastro manual provisório.
class DrawsView extends StatefulWidget {
  const DrawsView({
    super.key,
    required this.viewModel,
  });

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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buscar concurso específico'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Número do concurso',
            hintText: 'Ex.: 2850',
          ),
          onSubmitted: (value) {
            final parsed = int.tryParse(value.trim());
            if (parsed != null && parsed >= 1) {
              Navigator.of(dialogContext).pop(parsed);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 1) {
                Navigator.of(dialogContext).pop(parsed);
              }
            },
            child: const Text('Buscar'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (contestNumber == null) return;
    await widget.viewModel.syncContest(contestNumber);
  }

  Future<void> _confirmDeleteManual(DrawResult draw) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir sorteio manual'),
        content: Text(
          'Deseja excluir o concurso manual #${draw.contestNumber}?',
        ),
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
    if (confirmed != true) return;
    await widget.viewModel.deleteManualDraw(draw.contestNumber);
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
        final hasDivergence =
            outcome != null &&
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
                    onPressed:
                        viewModel.isBusy ? null : _openSyncContestDialog,
                    icon: const Icon(Icons.manage_search, size: 18),
                    label: const Text('Buscar concurso específico'),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        viewModel.isBusy ? null : viewModel.syncFullHistory,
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
                _DivergenceAlertBanner(
                  outcome: outcome,
                  onDismiss: viewModel.clearMessages,
                ),
              ] else if (viewModel.errorMessage != null) ...[
                const SizedBox(height: 12),
                _FeedbackBanner(
                  message: viewModel.errorMessage!,
                  isError: true,
                  onDismiss: viewModel.clearMessages,
                ),
              ] else if (viewModel.statusMessage != null) ...[
                const SizedBox(height: 12),
                _FeedbackBanner(
                  message: viewModel.statusMessage!,
                  isError: false,
                  onDismiss: viewModel.clearMessages,
                ),
              ],
              const SizedBox(height: 16),
              Expanded(
                child: draws.isEmpty
                    ? _EmptyDrawsState(
                        hasSearch: viewModel.searchQuery.trim().isNotEmpty,
                        onCreateManual: _openManualDialog,
                      )
                    : ListView.separated(
                        itemCount: draws.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final draw = draws[index];
                          return _DrawCard(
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

class _DrawCard extends StatelessWidget {
  const _DrawCard({
    required this.draw,
    this.onEditManual,
    this.onDeleteManual,
  });

  final DrawResult draw;
  final VoidCallback? onEditManual;
  final VoidCallback? onDeleteManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isManual = draw.isProvisionalManual;

    final badgeBackground = isManual
        ? colorScheme.tertiaryContainer
        : colorScheme.primaryContainer;
    final badgeForeground = isManual
        ? colorScheme.onTertiaryContainer
        : colorScheme.onPrimaryContainer;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Concurso #${draw.contestNumber}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      BrlFormatter.formatDate(draw.drawDate),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    isManual ? 'Manual / Provisório' : 'Oficial',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeForeground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final number in draw.numbers)
                  NumberBall(
                    number: number,
                    state: isManual ? BallState.manual : BallState.drawn,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (draw.hasPrizeBreakdown)
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  if (draw.senaPrize != null)
                    _PrizeChip(
                      label: 'Sena',
                      value: BrlFormatter.formatCurrency(draw.senaPrize!),
                    ),
                  if (draw.quinaPrize != null)
                    _PrizeChip(
                      label: 'Quina',
                      value: BrlFormatter.formatCurrency(draw.quinaPrize!),
                    ),
                  if (draw.quadraPrize != null)
                    _PrizeChip(
                      label: 'Quadra',
                      value: BrlFormatter.formatCurrency(draw.quadraPrize!),
                    ),
                ],
              )
            else
              Text(
                'Sem rateio',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            if (isManual) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: onEditManual,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: onDeleteManual,
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    label: Text(
                      'Excluir',
                      style: TextStyle(color: colorScheme.error),
                    ),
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

class _PrizeChip extends StatelessWidget {
  const _PrizeChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text.rich(
      TextSpan(
        style: theme.textTheme.bodySmall,
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _DivergenceAlertBanner extends StatelessWidget {
  const _DivergenceAlertBanner({
    required this.outcome,
    required this.onDismiss,
  });

  final SyncDrawOutcome outcome;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final diff = outcome.diff!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Divergência detectada no concurso #${outcome.draw.contestNumber}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'O resultado oficial substituiu o registro manual. '
                  'Apenas no manual: ${BrlFormatter.formatNumbers(diff.onlyInManual)}. '
                  'Apenas no oficial: ${BrlFormatter.formatNumbers(diff.onlyInOfficial)}.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Fechar alerta',
            onPressed: onDismiss,
            icon: Icon(Icons.close, color: colorScheme.onErrorContainer),
          ),
        ],
      ),
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.isError,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bg = isError
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer;
    final fg = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: fg),
            ),
          ),
          IconButton(
            tooltip: 'Fechar aviso',
            icon: Icon(Icons.close, color: fg, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _EmptyDrawsState extends StatelessWidget {
  const _EmptyDrawsState({
    required this.hasSearch,
    required this.onCreateManual,
  });

  final bool hasSearch;
  final VoidCallback onCreateManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasSearch ? Icons.search_off : Icons.casino_outlined,
                    size: 48,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    hasSearch
                        ? 'Nenhum concurso encontrado'
                        : 'Nenhum sorteio salvo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasSearch
                        ? 'Tente pesquisar por outro número ou data (dd/MM/aaaa).'
                        : 'Sincronize os resultados oficiais ou cadastre um '
                              'concurso manual provisório.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!hasSearch) ...[
                    const SizedBox(height: 16),
                    FilledButton.tonalIcon(
                      onPressed: onCreateManual,
                      icon: const Icon(Icons.edit_note),
                      label: const Text('Novo Manual / Provisório'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
