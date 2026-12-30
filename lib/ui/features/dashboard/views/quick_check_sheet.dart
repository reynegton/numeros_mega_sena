import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/volante_grid.dart';
import '../view_models/dashboard_view_model.dart';

enum QuickCheckMode { simulate, manual }

/// Modal/sheet do "Modo Ansiedade": permite simular dezenas sem salvar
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
      showDragHandle: false,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (context) => QuickCheckSheet(viewModel: viewModel),
    );
  }

  @override
  State<QuickCheckSheet> createState() => _QuickCheckSheetState();
}

class _QuickCheckSheetState extends State<QuickCheckSheet> {
  QuickCheckMode _mode = QuickCheckMode.simulate;
  late LotteryGameType _selectedGameType;
  List<int> _selectedNumbers = const [];
  List<int> _secondaryNumbers = const [];
  bool _isSaving = false;
  String? _validationError;

  late final TextEditingController _contestController;
  late final TextEditingController _senaPrizeController;
  late final TextEditingController _quinaPrizeController;
  late final TextEditingController _quadraPrizeController;
  final Map<String, TextEditingController> _dynamicTierControllers = {};

  @override
  void initState() {
    super.initState();
    _selectedGameType = widget.viewModel.activeGameType;
    _contestController = TextEditingController(
      text: widget.viewModel
          .suggestedNextContestFor(_selectedGameType)
          .toString(),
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
    for (final controller in _dynamicTierControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerForDynamicTier(
    LotteryGameType gameType,
    PrizeTierSpec tier,
  ) {
    final key = '${gameType.apiSlug}_${tier.tier}';
    return _dynamicTierControllers.putIfAbsent(
      key,
      TextEditingController.new,
    );
  }

  void _onGameTypeChanged(LotteryGameType next) {
    if (next == _selectedGameType) return;
    setState(() {
      _selectedGameType = next;
      _selectedNumbers = const [];
      _secondaryNumbers = const [];
      _validationError = null;
      _contestController.text = widget.viewModel
          .suggestedNextContestFor(next)
          .toString();
    });
  }

  double? _parseOptionalCurrency(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    var normalized = trimmed.replaceFirst(RegExp(r'^R\$\s*'), '').trim();
    if (normalized.isEmpty ||
        !RegExp(r'^[0-9]+(?:[.,][0-9]+)*$').hasMatch(normalized)) {
      return null;
    }

    if (normalized.contains(',') && normalized.contains('.')) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else if (normalized.contains(',')) {
      normalized = normalized.replaceAll(',', '.');
    }
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed.isNaN || !parsed.isFinite) {
      return null;
    }
    return parsed;
  }

  Future<void> _saveManual() async {
    final spec = _selectedGameType.spec;
    if (_selectedNumbers.length != spec.drawnCount) {
      setState(() {
        _validationError =
            'Selecione exatamente ${spec.drawnCount} dezenas.';
      });
      return;
    }

    if (spec.hasSecondaryDraw &&
        _secondaryNumbers.isNotEmpty &&
        _secondaryNumbers.length != spec.drawnCount) {
      setState(() {
        _validationError =
            'Selecione exatamente ${spec.drawnCount} dezenas no 2º sorteio (ou deixe vazio).';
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

    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;
    List<PrizeTierResult>? dynamicPrizeTiers;

    if (_selectedGameType == LotteryGameType.megaSena) {
      senaPrize = _parseOptionalCurrency(_senaPrizeController.text);
      quinaPrize = _parseOptionalCurrency(_quinaPrizeController.text);
      quadraPrize = _parseOptionalCurrency(_quadraPrizeController.text);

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
    } else {
      final parsedTiers = <PrizeTierResult>[];
      for (final tier in spec.prizeTiers) {
        final rawText = _controllerForDynamicTier(
          _selectedGameType,
          tier,
        ).text;
        final parsed = _parseOptionalCurrency(rawText);
        if (rawText.trim().isNotEmpty && (parsed == null || parsed < 0)) {
          setState(() {
            _validationError = 'Verifique os valores opcionais de rateio.';
          });
          return;
        }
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

    setState(() {
      _isSaving = true;
      _validationError = null;
    });

    try {
      await widget.viewModel.saveManualProvisional(
        contestNumber: contestNumber,
        numbers: _selectedNumbers,
        gameType: _selectedGameType,
        secondaryNumbers:
            spec.hasSecondaryDraw &&
                _secondaryNumbers.length == spec.drawnCount
            ? _secondaryNumbers
            : null,
        senaPrize: senaPrize,
        quinaPrize: quinaPrize,
        quadraPrize: quadraPrize,
        prizeTiers: dynamicPrizeTiers,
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
    final colors = AppColors.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final spec = _selectedGameType.spec;

    final hasValidPrimary = _selectedNumbers.length == spec.drawnCount;
    final hasValidSecondary =
        !spec.hasSecondaryDraw ||
        _secondaryNumbers.isEmpty ||
        _secondaryNumbers.length == spec.drawnCount;

    final simulation =
        _mode == QuickCheckMode.simulate && hasValidPrimary && hasValidSecondary
            ? widget.viewModel.simulateNumbers(
                _selectedNumbers,
                gameType: _selectedGameType,
                secondaryNumbers:
                    spec.hasSecondaryDraw &&
                        _secondaryNumbers.length == spec.drawnCount
                    ? _secondaryNumbers
                    : null,
              )
            : null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Conferência Rápida / Manual',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Simule dezenas sem salvar ou registre um resultado provisório.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close,
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              LotteryFilterBar.requiredLottery(
                key: const Key('quick_check_lottery_filter'),
                selected: _selectedGameType,
                onSelected: _onGameTypeChanged,
              ),
              const SizedBox(height: AppSpacing.lg),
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
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: colors.border),
                ),
                child: VolanteGrid(
                  gameType: _selectedGameType,
                  selectedNumbers: _selectedNumbers.toSet(),
                  minSelection: spec.drawnCount,
                  maxSelection: spec.drawnCount,
                  title: spec.hasSecondaryDraw
                      ? 'Dezenas do 1º sorteio'
                      : 'Dezenas sorteadas',
                  onChanged: (next) {
                    setState(() {
                      _selectedNumbers = next;
                      _validationError = null;
                    });
                  },
                ),
              ),
              if (spec.hasSecondaryDraw) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: colors.subtleSurface,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: colors.border),
                  ),
                  child: VolanteGrid(
                    key: const Key('quick_check_secondary_volante'),
                    gameType: _selectedGameType,
                    selectedNumbers: _secondaryNumbers.toSet(),
                    minSelection: spec.drawnCount,
                    maxSelection: spec.drawnCount,
                    title: 'Dezenas do 2º sorteio (opcional)',
                    onChanged: (next) {
                      setState(() {
                        _secondaryNumbers = next;
                        _validationError = null;
                      });
                    },
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (_validationError != null) ...[
                AppBanner(
                  tone: AppBannerTone.error,
                  message: _validationError!,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_mode == QuickCheckMode.simulate) ...[
                if (simulation == null)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: colors.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            hasValidPrimary && !hasValidSecondary
                                ? 'Complete as ${spec.drawnCount} dezenas do 2º sorteio (ou limpe a seleção) para simular.'
                                : 'Selecione ${spec.drawnCount} dezenas para testar instantaneamente contra seus bilhetes ativos e favoritos.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  _SimulationResultsSection(
                    gameType: _selectedGameType,
                    simulation: simulation,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    key: const Key('switch_to_manual_button'),
                    onPressed: () {
                      setState(() {
                        _mode = QuickCheckMode.manual;
                        _validationError = null;
                      });
                    },
                    icon: const Icon(Icons.save_outlined, size: 18),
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
                const SizedBox(height: AppSpacing.md),
                Material(
                  color: colors.card,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: BorderSide(color: colors.border),
                  ),
                  child: Theme(
                    data: theme.copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      key: const Key('optional_prize_tile'),
                      title: const Text('Rateio opcional'),
                      subtitle: Text(
                        _selectedGameType == LotteryGameType.megaSena
                            ? 'Sena, Quina e Quadra'
                            : spec.prizeTiers.map((t) => t.label).join(', '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      children: _selectedGameType == LotteryGameType.megaSena
                          ? [
                              const SizedBox(height: AppSpacing.sm),
                              TextFormField(
                                key: const Key('manual_sena_prize_field'),
                                controller: _senaPrizeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Prêmio Sena (R\$)',
                                  hintText: 'Ex.: 15000000,00',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key('manual_quina_prize_field'),
                                controller: _quinaPrizeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Prêmio Quina (R\$)',
                                  hintText: 'Ex.: 45000,00',
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              TextFormField(
                                key: const Key('manual_quadra_prize_field'),
                                controller: _quadraPrizeController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Prêmio Quadra (R\$)',
                                  hintText: 'Ex.: 950,00',
                                ),
                              ),
                            ]
                          : [
                              for (var i = 0; i < spec.prizeTiers.length; i++)
                                ...[
                                  SizedBox(
                                    height: i == 0
                                        ? AppSpacing.sm
                                        : AppSpacing.md,
                                  ),
                                  TextFormField(
                                    key: Key(
                                      'manual_tier_${spec.prizeTiers[i].tier}_prize_field',
                                    ),
                                    controller: _controllerForDynamicTier(
                                      _selectedGameType,
                                      spec.prizeTiers[i],
                                    ),
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: InputDecoration(
                                      labelText:
                                          'Prêmio ${spec.prizeTiers[i].label} (R\$)',
                                    ),
                                  ),
                                ],
                            ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  key: const Key('save_manual_button'),
                  onPressed: _isSaving ? null : _saveManual,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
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
  const _SimulationResultsSection({
    required this.gameType,
    required this.simulation,
  });

  final LotteryGameType gameType;
  final SimulationResult simulation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Resultado da simulação (não salvo)',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Bilhetes ativos (${simulation.tickets.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (simulation.tickets.isEmpty)
          Text(
            'Nenhum bilhete ativo cadastrado.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
            ),
          )
        else
          for (var i = 0; i < simulation.tickets.length; i++) ...[
            _SimulatedTicketCard(
              gameType: gameType,
              result: simulation.tickets[i],
            ),
            if (i < simulation.tickets.length - 1)
              const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Favoritos (${simulation.favorites.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (simulation.favorites.isEmpty)
          Text(
            'Nenhum jogo favorito cadastrado.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
            ),
          )
        else
          for (var i = 0; i < simulation.favorites.length; i++) ...[
            _SimulatedGameRow(
              gameType: gameType,
              result: simulation.favorites[i],
            ),
            if (i < simulation.favorites.length - 1)
              const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _SimulatedTicketCard extends StatelessWidget {
  const _SimulatedTicketCard({
    required this.gameType,
    required this.result,
  });

  final LotteryGameType gameType;
  final TicketContestCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final ticket = result.ticket;
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!
        : 'Bilhete #${ticket.startContest}';
    final candidates = result.hasAnyWin
        ? result.gameResults.where((game) => game.isWinner)
        : result.gameResults;
    final maxHits = candidates.fold<int>(
      0,
      (best, game) {
        final primaryHits = game.hitCount;
        final secondaryHits = gameType.spec.hasSecondaryDraw
            ? game.secondaryHitCount
            : 0;
        final gameBest = primaryHits > secondaryHits
            ? primaryHits
            : secondaryHits;
        return gameBest > best ? gameBest : best;
      },
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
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
                const SizedBox(height: 2),
                Text(
                  '${ticket.games.length} jogo(s)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _HitChip(
            gameType: gameType,
            hits: maxHits,
            isWinner: result.hasAnyWin,
          ),
        ],
      ),
    );
  }
}

class _SimulatedGameRow extends StatelessWidget {
  const _SimulatedGameRow({
    required this.gameType,
    required this.result,
  });

  final LotteryGameType gameType;
  final GameCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final label = result.game.label ?? 'Favorito';
    final displayHits =
        gameType.spec.hasSecondaryDraw &&
            result.secondaryHitCount > result.hitCount
        ? result.secondaryHitCount
        : result.hitCount;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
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
          const SizedBox(width: AppSpacing.sm),
          _HitChip(
            gameType: gameType,
            hits: displayHits,
            isWinner: result.isWinner,
          ),
        ],
      ),
    );
  }
}

class _HitChip extends StatelessWidget {
  const _HitChip({
    required this.gameType,
    required this.hits,
    required this.isWinner,
  });

  final LotteryGameType gameType;
  final int hits;
  final bool isWinner;

  String _formatLabel() {
    if (gameType == LotteryGameType.megaSena) {
      return switch (hits) {
        6 => 'Sena (6)',
        5 => 'Quina (5)',
        4 => 'Quadra (4)',
        _ => '$hits acerto(s)',
      };
    }

    PrizeTierSpec? matchedTier;
    for (final tier in gameType.spec.prizeTiers) {
      if (tier.hitCount == hits) {
        matchedTier = tier;
        break;
      }
    }
    if (matchedTier != null) {
      return matchedTier.label.contains('acertos')
          ? matchedTier.label
          : '${matchedTier.label} ($hits)';
    }
    return '$hits acerto(s)';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = _formatLabel();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWinner ? colors.positiveContainer : colors.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isWinner
              ? colors.positive.withValues(alpha: 0.25)
              : colors.border,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isWinner ? colors.onPositiveContainer : colors.textMuted,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
