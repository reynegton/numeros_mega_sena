import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/bulk_game_parser.dart';
import '../../../core/services/file_picker_service.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../view_models/tickets_view_model.dart';
import 'widgets/ticket_added_games_list.dart';
import 'widgets/ticket_bolao_section.dart';
import 'widgets/ticket_game_input_section.dart';

/// Diálogo para criação ou edição de bilhetes (Volante, Entrada Rápida, Teimosinha e Bolão).
class TicketFormDialog extends StatefulWidget {
  const TicketFormDialog({
    super.key,
    required this.viewModel,
    this.existingTicket,
    this.filePickerService,
  });

  final TicketsViewModel viewModel;
  final Ticket? existingTicket;
  final FilePickerService? filePickerService;

  /// Abre o diálogo de cadastro/edição de bilhete.
  static Future<Ticket?> show(
    BuildContext context, {
    required TicketsViewModel viewModel,
    Ticket? existingTicket,
    FilePickerService? filePickerService,
  }) {
    return showDialog<Ticket>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TicketFormDialog(
        viewModel: viewModel,
        existingTicket: existingTicket,
        filePickerService: filePickerService,
      ),
    );
  }

  @override
  State<TicketFormDialog> createState() => _TicketFormDialogState();
}

class _TicketFormDialogState extends State<TicketFormDialog> {
  static const _uuid = Uuid();

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  final TextEditingController _bulkController = TextEditingController();
  late final TicketBolaoController _bolaoController;

  late LotteryGameType _selectedGameType;
  late List<TicketGame> _games;

  BulkParseResult _bulkParseResult = BulkParseResult(
    validGames: const [],
    errors: const [],
  );
  String? _gamesError;
  String? _importError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTicket;
    _selectedGameType =
        existing?.gameType ??
        widget.viewModel.activeGameTypeFilter ??
        LotteryGameType.megaSena;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _games = existing == null ? [] : List<TicketGame>.from(existing.games);

    final initialTheoreticalCost = widget.viewModel.calculateTheoreticalCost(
      _games.map((game) => game.numbers.length).toList(growable: false),
      existing?.contestCount ?? 1,
      gameType: _selectedGameType,
    );
    _bolaoController = TicketBolaoController(
      existingTicket: existing,
      suggestedNextContest: widget.viewModel.suggestedNextContestFor(
        _selectedGameType,
      ),
      initialTheoreticalCost: initialTheoreticalCost,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _bulkController.dispose();
    _bolaoController.dispose();
    super.dispose();
  }

  void _onGameTypeChanged(LotteryGameType next) {
    if (next == _selectedGameType || widget.existingTicket != null) return;
    setState(() {
      _selectedGameType = next;
      _games.clear();
      _gamesError = null;
      _importError = null;
      _bulkController.clear();
      _bulkParseResult = BulkParseResult(
        validGames: const [],
        errors: const [],
      );
      _bolaoController.startContestController.text = widget.viewModel
          .suggestedNextContestFor(next)
          .toString();
    });
    _bolaoController.contestCountController.text = '1';
    _bolaoController.resetAmountToTheoretical(_computeTheoreticalCost());
  }

  double _computeTheoreticalCost() {
    return widget.viewModel.calculateTheoreticalCost(
      _games.map((game) => game.numbers.length).toList(growable: false),
      _bolaoController.parsedContestCount,
      gameType: _selectedGameType,
    );
  }

  void _syncAmountPaidIfAuto() {
    _bolaoController.syncTheoreticalCost(_computeTheoreticalCost());
  }

  void _addVolanteGame(List<int> numbers) {
    setState(() {
      _games.add(
        TicketGame(
          id: _uuid.v4(),
          numbers: numbers,
          gameType: _selectedGameType,
        ),
      );
      _gamesError = null;
      _syncAmountPaidIfAuto();
    });
  }

  void _onBulkTextChanged(String text) {
    setState(() {
      _importError = null;
      _bulkParseResult = widget.viewModel.parseBulkGames(
        text,
        gameType: _selectedGameType,
      );
    });
  }

  void _addValidBulkGames() {
    if (_bulkParseResult.validGames.isEmpty) return;

    setState(() {
      for (final parsed in _bulkParseResult.validGames) {
        _games.add(
          TicketGame(
            id: _uuid.v4(),
            numbers: parsed.numbers,
            label: parsed.label,
            gameType: _selectedGameType,
          ),
        );
      }
      _bulkController.clear();
      _bulkParseResult = BulkParseResult(
        validGames: const [],
        errors: const [],
      );
      _gamesError = null;
      _syncAmountPaidIfAuto();
    });
  }

  FilePickerService _resolveFilePickerService() {
    if (widget.filePickerService != null) {
      return widget.filePickerService!;
    }
    try {
      return context.read<FilePickerService>();
    } on ProviderNotFoundException {
      return const FilePickerService();
    }
  }

  Future<void> _importFile() async {
    setState(() => _importError = null);
    try {
      final content = await _resolveFilePickerService().pickTextFile(
        dialogTitle: 'Importar jogos (.txt/.csv)',
        allowedExtensions: const ['txt', 'csv'],
        allowMalformed: true,
      );
      if (content == null || !mounted) return;

      setState(() {
        _bulkController.text = content;
        _bulkParseResult = widget.viewModel.parseBulkGames(
          content,
          gameType: _selectedGameType,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _importError = 'Erro ao importar arquivo: $error';
      });
    }
  }

  void _removeGame(int index) {
    setState(() {
      _games.removeAt(index);
      _syncAmountPaidIfAuto();
    });
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (_games.isEmpty) {
      setState(() {
        _gamesError = 'Adicione ao menos um jogo ao bilhete.';
      });
      return;
    }
    if (!formValid) return;

    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();
    final existing = widget.existingTicket;

    final ticket = Ticket(
      id: existing?.id ?? _uuid.v4(),
      gameType: _selectedGameType,
      title: title.isEmpty ? null : title,
      startContest: _bolaoController.startContest,
      contestCount: _bolaoController.contestCount,
      games: _games,
      isBolao: _bolaoController.isBolao,
      totalShares: _bolaoController.totalShares,
      myShares: _bolaoController.myShares,
      amountPaid: _bolaoController.amountPaid,
      createdAt: existing?.createdAt ?? DateTime.now(),
      notes: notes.isEmpty ? null : notes,
    );

    setState(() => _isSaving = true);
    try {
      await widget.viewModel.saveTicket(ticket);
      if (!mounted) return;
      Navigator.of(context).pop(ticket);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final isEditing = widget.existingTicket != null;
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final isCompact = viewportWidth < 420;
    final contentPadding = isCompact ? AppSpacing.md : AppSpacing.xl;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: isCompact ? AppSpacing.md : AppSpacing.lg,
        vertical: AppSpacing.lg,
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 940),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                contentPadding,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar Bilhete' : 'Novo Bilhete',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: 'Fechar',
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(contentPadding),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isEditing) ...[
                        LotteryFilterBar.requiredLottery(
                          key: const Key('ticket_form_lottery_filter'),
                          selected: _selectedGameType,
                          onSelected: _onGameTypeChanged,
                          useShortNames: true,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ] else ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: LotteryModalityBadge(
                            gameType: _selectedGameType,
                            useFullName: true,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Container(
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
                              'Dados do bilhete',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              controller: _titleController,
                              decoration: InputDecoration(
                                fillColor: colors.card,
                                labelText: 'Título (opcional)',
                                hintText: 'Ex.: Bolão da Firma',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TicketBolaoSection(
                              controller: _bolaoController,
                              computeTheoreticalCost: _computeTheoreticalCost,
                              gameType: _selectedGameType,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _notesController,
                              maxLines: 2,
                              decoration: InputDecoration(
                                fillColor: colors.card,
                                labelText: 'Observações (opcional)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TicketGameInputSection(
                        gameType: _selectedGameType,
                        bulkController: _bulkController,
                        bulkParseResult: _bulkParseResult,
                        importError: _importError,
                        onAddVolanteGame: _addVolanteGame,
                        onBulkTextChanged: _onBulkTextChanged,
                        onImportFile: _importFile,
                        onAddValidBulkGames: _addValidBulkGames,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      TicketAddedGamesList(
                        games: _games,
                        gamesError: _gamesError,
                        onRemoveGame: _removeGame,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: colors.border),
            Container(
              color: colors.subtleSurface,
              padding: EdgeInsets.symmetric(
                horizontal: contentPadding,
                vertical: AppSpacing.md,
              ),
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                  FilledButton(
                    onPressed: _isSaving ? null : _submit,
                    child: Text(isEditing ? 'Salvar alterações' : 'Salvar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
