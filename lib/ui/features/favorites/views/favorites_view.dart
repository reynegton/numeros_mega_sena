import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/use_cases/prize_calculator.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/number_ball.dart';
import '../../../core/widgets/volante_grid.dart';
import '../view_models/favorites_view_model.dart';

/// Tela de gestão de jogos favoritos / fixos.
class FavoritesView extends StatelessWidget {
  const FavoritesView({
    super.key,
    required this.viewModel,
    this.onTestInHistory,
  });

  final FavoritesViewModel viewModel;
  final ValueChanged<List<int>>? onTestInHistory;

  Future<void> _openEditor(
    BuildContext context, {
    FavoriteGame? existing,
  }) async {
    final saved = await showDialog<FavoriteGame>(
      context: context,
      builder: (_) => _FavoriteEditorDialog(
        existing: existing,
        simpleBetPrice: viewModel.simpleBetPrice,
      ),
    );
    if (saved == null) return;

    try {
      await viewModel.saveFavorite(saved);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Favorito "${saved.name}" criado.'
                : 'Favorito "${saved.name}" atualizado.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao salvar favorito: $error')),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    FavoriteGame favorite,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir favorito'),
        content: Text('Deseja remover o jogo favorito "${favorite.name}"?'),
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

    await viewModel.deleteFavorite(favorite.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Favorito "${favorite.name}" excluído.')),
    );
  }

  Future<void> _betOnNextContest(
    BuildContext context,
    FavoriteGame favorite,
  ) async {
    try {
      final ticket = await viewModel.betFavoriteOnNextContest(favorite);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bilhete criado para o concurso #${ticket.startContest} '
            '(${BrlFormatter.formatCurrency(ticket.amountPaid)}).',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao criar bilhete: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final favorites = viewModel.favorites;
        final latestDraw = viewModel.latestDraw;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Favoritos / Fixos',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Próximo concurso sugerido: #${viewModel.suggestedNextContest}'
                        '${latestDraw != null ? ' • Último: #${latestDraw.contestNumber}' : ''}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => _openEditor(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Novo favorito'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: favorites.isEmpty
                    ? _EmptyFavoritesState(
                        onCreate: () => _openEditor(context),
                      )
                    : ListView.separated(
                        itemCount: favorites.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final favorite = favorites[index];
                          final latestCheck = viewModel.checkAgainstLatest(
                            favorite,
                          );
                          return _FavoriteCard(
                            favorite: favorite,
                            latestDraw: latestDraw,
                            latestCheck: latestCheck,
                            estimatedCost: viewModel.calculateCost(favorite),
                            onBetNext: () => _betOnNextContest(
                              context,
                              favorite,
                            ),
                            onTestInHistory: onTestInHistory == null
                                ? null
                                : () => onTestInHistory!(favorite.numbers),
                            onEdit: () => _openEditor(
                              context,
                              existing: favorite,
                            ),
                            onDelete: () => _confirmDelete(context, favorite),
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

class _FavoriteCard extends StatelessWidget {
  const _FavoriteCard({
    required this.favorite,
    required this.latestDraw,
    required this.latestCheck,
    required this.estimatedCost,
    required this.onBetNext,
    required this.onTestInHistory,
    required this.onEdit,
    required this.onDelete,
  });

  final FavoriteGame favorite;
  final DrawResult? latestDraw;
  final GameCheckResult? latestCheck;
  final double estimatedCost;
  final VoidCallback onBetNext;
  final VoidCallback? onTestInHistory;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final matchedSet = latestCheck?.matchedNumbers.toSet() ?? const <int>{};
    final hitCount = latestCheck?.hitCount ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        favorite.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${favorite.numbers.length} dezenas • '
                        '${BrlFormatter.formatCurrency(estimatedCost)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (latestDraw != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: hitCount >= 4
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#${latestDraw!.contestNumber}: $hitCount '
                      '${hitCount == 1 ? 'acerto' : 'acertos'}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: hitCount >= 4
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            if (favorite.notes != null && favorite.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                favorite.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final number in favorite.numbers)
                  NumberBall(
                    number: number,
                    state: matchedSet.contains(number)
                        ? BallState.matched
                        : BallState.normal,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: onBetNext,
                  icon: const Icon(Icons.confirmation_number_outlined, size: 18),
                  label: const Text('Apostar no próximo'),
                ),
                OutlinedButton.icon(
                  onPressed: onTestInHistory,
                  icon: const Icon(Icons.history, size: 18),
                  label: const Text('Testar no histórico'),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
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
        ),
      ),
    );
  }
}

class _EmptyFavoritesState extends StatelessWidget {
  const _EmptyFavoritesState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.star_outline_rounded,
                  size: 48,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Nenhum favorito cadastrado',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Salve suas dezenas fixas para apostar em 1 clique ou testar '
                  'no histórico de sorteios.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add),
                  label: const Text('Criar primeiro favorito'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoriteEditorDialog extends StatefulWidget {
  const _FavoriteEditorDialog({
    this.existing,
    required this.simpleBetPrice,
  });

  final FavoriteGame? existing;
  final double simpleBetPrice;

  @override
  State<_FavoriteEditorDialog> createState() => _FavoriteEditorDialogState();
}

class _FavoriteEditorDialogState extends State<_FavoriteEditorDialog> {
  static const _uuid = Uuid();
  static const _prizeCalculator = PrizeCalculator();

  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late Set<int> _selectedNumbers;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _notesController = TextEditingController(
      text: widget.existing?.notes ?? '',
    );
    _selectedNumbers = Set<int>.from(widget.existing?.numbers ?? const <int>[]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _validationError = 'Informe um nome para o favorito.');
      return;
    }
    if (_selectedNumbers.length < 6 || _selectedNumbers.length > 20) {
      setState(
        () => _validationError = 'Selecione entre 6 e 20 dezenas no volante.',
      );
      return;
    }

    final notesText = _notesController.text.trim();
    final existing = widget.existing;
    final favorite = FavoriteGame(
      id: existing?.id ?? _uuid.v4(),
      name: name,
      numbers: _selectedNumbers.toList()..sort(),
      createdAt: existing?.createdAt ?? DateTime.now(),
      notes: notesText.isEmpty ? null : notesText,
    );
    Navigator.of(context).pop(favorite);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existing != null;
    final hasValidSelection =
        _selectedNumbers.length >= 6 && _selectedNumbers.length <= 20;
    final costPreview = hasValidSelection
        ? _prizeCalculator.calculateGameCost(
            _selectedNumbers.length,
            simpleBetPrice: widget.simpleBetPrice,
          )
        : null;

    return AlertDialog(
      title: Text(isEditing ? 'Editar favorito' : 'Novo favorito'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do favorito',
                  hintText: 'Ex.: Jogo da Família',
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              VolanteGrid(
                title: 'Escolha de 6 a 20 dezenas',
                selectedNumbers: _selectedNumbers,
                minSelection: 6,
                maxSelection: 20,
                onChanged: (next) {
                  setState(() {
                    _selectedNumbers = next.toSet();
                    _validationError = null;
                  });
                },
              ),
              if (costPreview != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Custo estimado por concurso: '
                  '${BrlFormatter.formatCurrency(costPreview)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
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
