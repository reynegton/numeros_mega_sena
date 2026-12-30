import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/use_cases/prize_calculator.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/number_ball.dart';
import '../../../core/widgets/page_scaffold.dart';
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
  final void Function(List<int> numbers, LotteryGameType gameType)? onTestInHistory;

  Future<void> _openEditor(
    BuildContext context, {
    FavoriteGame? existing,
  }) async {
    final saved = await showDialog<FavoriteGame>(
      context: context,
      builder: (_) => _FavoriteEditorDialog(
        existing: existing,
        initialGameType:
            existing?.gameType ??
            viewModel.activeGameTypeFilter ??
            LotteryGameType.megaSena,
        simpleBetPrices: viewModel.simpleBetPrices,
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

    try {
      await viewModel.deleteFavorite(favorite.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Favorito "${favorite.name}" excluído.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao excluir favorito: $error')),
      );
    }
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
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final favorites = viewModel.favorites;
        final hasAnyFavorite = viewModel.allFavorites.isNotEmpty;
        final latestDraw = viewModel.latestDraw;
        final activeGameType = viewModel.activeGameTypeFilter;

        return PageContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Favoritos / Fixos',
                subtitle: activeGameType == null
                    ? 'Gerencie suas dezenas fixas de todas as modalidades.'
                    : 'Próximo concurso sugerido: #${viewModel.suggestedNextContest}'
                          '${latestDraw != null ? ' • Último: #${latestDraw.contestNumber}' : ''}',
                trailing: FilledButton.icon(
                  onPressed: () => _openEditor(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Novo favorito'),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              LotteryFilterBar(
                key: const Key('favorites_lottery_filter'),
                selected: viewModel.activeGameTypeFilter,
                onSelected: viewModel.setGameTypeFilter,
                includeAll: true,
                allLabel: 'Todas',
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: favorites.isEmpty
                    ? AppEmptyState(
                        icon: Icons.star_outline_rounded,
                        title: hasAnyFavorite
                            ? 'Nenhum favorito nesta modalidade'
                            : 'Nenhum favorito cadastrado',
                        description: hasAnyFavorite
                            ? 'Altere o filtro acima ou cadastre um novo favorito nesta modalidade.'
                            : 'Salve suas dezenas fixas para apostar em 1 clique ou testar '
                                  'no histórico de sorteios.',
                        action: hasAnyFavorite
                            ? OutlinedButton(
                                onPressed: () =>
                                    viewModel.setGameTypeFilter(null),
                                child: const Text('Mostrar todas'),
                              )
                            : FilledButton.icon(
                                onPressed: () => _openEditor(context),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Criar primeiro favorito'),
                              ),
                      )
                    : ListView.separated(
                        itemCount: favorites.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final favorite = favorites[index];
                          final favoriteLatestDraw = viewModel.latestDrawFor(
                            favorite.gameType,
                          );
                          final latestCheck = viewModel.checkAgainstLatest(
                            favorite,
                          );
                          return _FavoriteCard(
                            favorite: favorite,
                            latestDraw: favoriteLatestDraw,
                            latestCheck: latestCheck,
                            estimatedCost: viewModel.calculateCost(favorite),
                            onBetNext: () => _betOnNextContest(
                              context,
                              favorite,
                            ),
                            onTestInHistory: onTestInHistory == null
                                ? null
                                : () => onTestInHistory!(favorite.numbers, favorite.gameType),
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
    final colors = AppColors.of(context);
    final matchedSet = {
      ...?latestCheck?.matchedNumbers,
      ...?latestCheck?.secondaryMatchedNumbers,
    };
    final hitCount = latestCheck?.hitCount ?? 0;
    final hasSecondary =
        favorite.gameType.spec.hasSecondaryDraw &&
        latestDraw?.secondaryNumbers != null;
    final isWinningHit = latestCheck?.isWinner ?? false;
    final hitText = hasSecondary
        ? '#${latestDraw!.contestNumber}: $hitCount / ${latestCheck?.secondaryHitCount ?? 0} acertos'
        : '#${latestDraw?.contestNumber ?? 0}: $hitCount ${hitCount == 1 ? 'acerto' : 'acertos'}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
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
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LotteryModalityBadge(gameType: favorite.gameType),
                          Text(
                            '${favorite.numbers.length} dezenas • '
                            '${BrlFormatter.formatCurrency(estimatedCost)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (latestDraw != null) ...[
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: isWinningHit
                          ? colors.positiveContainer
                          : colors.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: isWinningHit
                            ? colors.positive.withValues(alpha: 0.32)
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      hitText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isWinningHit
                            ? colors.onPositiveContainer
                            : colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (favorite.notes != null && favorite.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                favorite.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.textMuted,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final number in favorite.numbers)
                  NumberBall(
                    number: number,
                    size: favorite.numbers.length > 20 ? 32 : 36,
                    state: matchedSet.contains(number)
                        ? BallState.matched
                        : BallState.normal,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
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
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.onSurface,
                  ),
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: colors.textMuted,
                  ),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.error,
                  ),
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: colorScheme.error,
                  ),
                  label: const Text('Excluir'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteEditorDialog extends StatefulWidget {
  const _FavoriteEditorDialog({
    this.existing,
    required this.initialGameType,
    required this.simpleBetPrices,
  });

  final FavoriteGame? existing;
  final LotteryGameType initialGameType;
  final Map<LotteryGameType, double> simpleBetPrices;

  @override
  State<_FavoriteEditorDialog> createState() => _FavoriteEditorDialogState();
}

class _FavoriteEditorDialogState extends State<_FavoriteEditorDialog> {
  static const _uuid = Uuid();
  static const _prizeCalculator = PrizeCalculator();

  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late LotteryGameType _selectedGameType;
  late Set<int> _selectedNumbers;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _selectedGameType = widget.existing?.gameType ?? widget.initialGameType;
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

  void _onGameTypeChanged(LotteryGameType next) {
    if (next == _selectedGameType || widget.existing != null) return;
    setState(() {
      _selectedGameType = next;
      _selectedNumbers = <int>{};
      _validationError = null;
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _validationError = 'Informe um nome para o favorito.');
      return;
    }

    final spec = _selectedGameType.spec;
    if (!spec.isValidBetSize(_selectedNumbers.length)) {
      final msg = spec.minBetNumbers == spec.maxBetNumbers
          ? 'Selecione exatamente ${spec.minBetNumbers} dezenas no volante.'
          : 'Selecione entre ${spec.minBetNumbers} e ${spec.maxBetNumbers} dezenas no volante.';
      setState(() => _validationError = msg);
      return;
    }

    final notesText = _notesController.text.trim();
    final existing = widget.existing;
    final favorite = FavoriteGame(
      id: existing?.id ?? _uuid.v4(),
      gameType: _selectedGameType,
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
    final colors = AppColors.of(context);
    final isEditing = widget.existing != null;
    final spec = _selectedGameType.spec;
    final hasValidSelection = spec.isValidBetSize(_selectedNumbers.length);
    final simpleBetPrice =
        widget.simpleBetPrices[_selectedGameType] ?? spec.defaultSimpleBetPrice;
    final costPreview = hasValidSelection
        ? _prizeCalculator.calculateGameCost(
            _selectedNumbers.length,
            simpleBetPrice: simpleBetPrice,
            gameType: _selectedGameType,
          )
        : null;
    final selectionHint = spec.minBetNumbers == spec.maxBetNumbers
        ? 'Escolha ${spec.minBetNumbers} dezenas'
        : 'Escolha de ${spec.minBetNumbers} a ${spec.maxBetNumbers} dezenas';

    return AlertDialog(
      title: Text(isEditing ? 'Editar favorito' : 'Novo favorito'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isEditing) ...[
                LotteryFilterBar.requiredLottery(
                  key: const Key('favorite_editor_lottery_filter'),
                  selected: _selectedGameType,
                  onSelected: _onGameTypeChanged,
                ),
                const SizedBox(height: AppSpacing.md),
              ] else ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: LotteryModalityBadge(
                    gameType: _selectedGameType,
                    useFullName: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nome do favorito',
                  hintText: 'Ex.: Jogo da Família',
                ),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: AppSpacing.lg),
              VolanteGrid(
                gameType: _selectedGameType,
                title: selectionHint,
                selectedNumbers: _selectedNumbers,
                minSelection: spec.minBetNumbers,
                maxSelection: spec.maxBetNumbers,
                onChanged: (next) {
                  setState(() {
                    _selectedNumbers = next.toSet();
                    _validationError = null;
                  });
                },
              ),
              if (costPreview != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: colors.positiveContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'Custo estimado por concurso: '
                    '${BrlFormatter.formatCurrency(costPreview)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onPositiveContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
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
