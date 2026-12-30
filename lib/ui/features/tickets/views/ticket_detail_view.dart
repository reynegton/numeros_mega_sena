import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/models/ticket.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_banner.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/number_ball.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/tickets_view_model.dart';
import 'ticket_form_dialog.dart';

/// Tela de detalhes e conferência concurso a concurso de um bilhete.
class TicketDetailView extends StatelessWidget {
  const TicketDetailView({
    super.key,
    required this.viewModel,
    required this.ticketId,
  });

  final TicketsViewModel viewModel;
  final String ticketId;

  Future<void> _confirmDelete(BuildContext context, Ticket ticket) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir bilhete'),
        content: const Text(
          'Tem certeza que deseja excluir este bilhete? Esta ação não pode ser desfeita.',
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
    await viewModel.deleteTicket(ticket.id);
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final ticket = viewModel.findTicketById(ticketId);
        if (ticket == null) {
          return Scaffold(
            backgroundColor: colors.canvas,
            appBar: AppBar(title: const Text('Bilhete')),
            body: const AppEmptyState(
              icon: Icons.confirmation_number_outlined,
              title: 'Bilhete não encontrado.',
              description:
                  'Este bilhete pode ter sido removido ou não está mais disponível.',
            ),
          );
        }

        final contestRange = ticket.isTeimosinha
            ? '#${ticket.startContest}–#${ticket.endContest}'
            : '#${ticket.startContest}';
        final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
            ? ticket.title!.trim()
            : 'Bilhete $contestRange';
        final statuses = viewModel.checkTicketForContests(ticket);
        final theme = Theme.of(context);

        return Scaffold(
          backgroundColor: colors.canvas,
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(
                onPressed: () => TicketFormDialog.show(
                  context,
                  viewModel: viewModel,
                  existingTicket: ticket,
                ),
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Editar',
              ),
              IconButton(
                onPressed: () => _confirmDelete(context, ticket),
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Excluir',
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: colors.border),
            ),
          ),
          body: SingleChildScrollView(
            child: PageContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryCard(
                    ticket: ticket,
                    contestRange: contestRange,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Conferência por concurso',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.subtleSurface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          '${statuses.length} '
                          '${statuses.length == 1 ? 'concurso' : 'concursos'}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (var i = 0; i < statuses.length; i++) ...[
                    _ContestCheckCard(
                      ticket: ticket,
                      status: statuses[i],
                    ),
                    if (i < statuses.length - 1)
                      const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.ticket,
    required this.contestRange,
  });

  final Ticket ticket;
  final String contestRange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);

    final typeLabel = switch ((ticket.isTeimosinha, ticket.isBolao)) {
      (true, true) => 'Teimosinha + Bolão',
      (true, false) => 'Teimosinha (${ticket.contestCount} concursos)',
      (false, true) => 'Bolão',
      (false, false) => 'Avulso',
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LotteryModalityBadge(
                  gameType: ticket.gameType,
                  useFullName: true,
                ),
                _TonePill(
                  label: typeLabel,
                  backgroundColor: ticket.isTeimosinha
                      ? colors.manualContainer
                      : colors.subtleSurface,
                  foregroundColor: ticket.isTeimosinha
                      ? colors.onManualContainer
                      : colorScheme.onSurface,
                  borderColor: ticket.isTeimosinha
                      ? colors.manual.withValues(alpha: 0.25)
                      : colors.border,
                ),
                if (ticket.isBolao)
                  _TonePill(
                    label: '${ticket.myShares}/${ticket.totalShares} cotas',
                    backgroundColor: colors.subtleSurface,
                    foregroundColor: colorScheme.onSurface,
                    borderColor: colors.border,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth = constraints.maxWidth < 420
                    ? (constraints.maxWidth - AppSpacing.md) / 2
                    : (constraints.maxWidth - AppSpacing.md * 2) / 3;

                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _InfoItem(
                        label: 'Concursos',
                        value: contestRange,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _InfoItem(
                        label: 'Valor pago',
                        value: BrlFormatter.formatCurrency(ticket.amountPaid),
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _InfoItem(
                        label: 'Jogos',
                        value: '${ticket.games.length}',
                      ),
                    ),
                  ],
                );
              },
            ),
            if (ticket.notes != null && ticket.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.subtleSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.notes_outlined,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        ticket.notes!.trim(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: colors.subtleSurface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

enum _ContestTone { waiting, lost, pendingRateio, won }

class _ContestCheckCard extends StatelessWidget {
  const _ContestCheckCard({
    required this.ticket,
    required this.status,
  });

  final Ticket ticket;
  final TicketContestStatus status;

  _ContestTone _resolveTone(TicketContestCheckResult? check) {
    if (check == null) return _ContestTone.waiting;
    if (!check.hasAnyWin) return _ContestTone.lost;
    if (check.isPendingOfficialRateio || check.hasSenaAccumulatedWarning) {
      return _ContestTone.pendingRateio;
    }
    return _ContestTone.won;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final draw = status.drawResult;
    final check = status.checkResult;
    final tone = _resolveTone(check);
    final isSenaGame =
        ticket.gameType == LotteryGameType.megaSena ||
        ticket.gameType == LotteryGameType.duplaSena;
    final hasSecondaryDraw =
        ticket.gameType.spec.hasSecondaryDraw &&
        draw?.secondaryNumbers != null &&
        draw!.secondaryNumbers!.isNotEmpty;

    final (
      cardBorder,
      headerBg,
      headerBorder,
      pillLabel,
      pillBg,
      pillFg,
      pillBorder,
    ) = switch (tone) {
      _ContestTone.won => (
        colors.positive.withValues(alpha: 0.45),
        colors.positiveContainer,
        colors.positive.withValues(alpha: 0.25),
        'Premiado',
        colors.positive,
        colorScheme.onPrimary,
        colors.positive,
      ),
      _ContestTone.pendingRateio => (
        colors.warning.withValues(alpha: 0.45),
        colors.warningContainer,
        colors.warning.withValues(alpha: 0.28),
        check?.hasSenaAccumulatedWarning == true
            ? (isSenaGame ? 'Sena acumulada' : 'Faixa acumulada')
            : 'Aguardando rateio',
        colors.card,
        colors.onWarningContainer,
        colors.warning.withValues(alpha: 0.45),
      ),
      _ContestTone.lost => (
        colors.border,
        colors.subtleSurface,
        colors.border,
        'Sem prêmio',
        colors.card,
        colors.textMuted,
        colors.border,
      ),
      _ContestTone.waiting => (
        colors.border,
        colors.subtleSurface,
        colors.border,
        'Pendente',
        colors.card,
        colors.textMuted,
        colors.border,
      ),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(
                bottom: BorderSide(color: headerBorder),
              ),
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Concurso #${status.contestNumber}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (draw?.drawDate != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        BrlFormatter.formatDate(draw!.drawDate),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
                _TonePill(
                  label: pillLabel,
                  backgroundColor: pillBg,
                  foregroundColor: pillFg,
                  borderColor: pillBorder,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (draw != null && draw.source == DrawSource.manual) ...[
                  _TonePill(
                    label: 'Resultado manual provisório',
                    backgroundColor: colors.manualContainer,
                    foregroundColor: colors.onManualContainer,
                    borderColor: colors.manual.withValues(alpha: 0.25),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (draw == null || check == null)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.subtleSurface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: colors.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.hourglass_empty,
                          size: 18,
                          color: colors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Aguardando sorteio',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Text(
                    hasSecondaryDraw ? '1º sorteio' : 'Dezenas sorteadas',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs + 2,
                    runSpacing: AppSpacing.xs + 2,
                    children: [
                      for (final number in draw.numbers)
                        NumberBall(
                          number: number,
                          state: BallState.drawn,
                          size: 32,
                        ),
                    ],
                  ),
                  if (hasSecondaryDraw) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '2º sorteio',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs + 2,
                      runSpacing: AppSpacing.xs + 2,
                      children: [
                        for (final number in draw.secondaryNumbers!)
                          NumberBall(
                            number: number,
                            state: BallState.drawn,
                            size: 32,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  for (var i = 0; i < check.gameResults.length; i++) ...[
                    _GameResultRow(
                      index: i,
                      gameType: ticket.gameType,
                      hasSecondaryDraw: hasSecondaryDraw,
                      result: check.gameResults[i],
                    ),
                    if (i < check.gameResults.length - 1)
                      Divider(height: AppSpacing.xl, color: colors.border),
                  ],
                  Divider(height: AppSpacing.xxl, color: colors.border),
                  _PrizeSummarySection(ticket: ticket, check: check),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GameResultRow extends StatelessWidget {
  const _GameResultRow({
    required this.index,
    required this.gameType,
    required this.hasSecondaryDraw,
    required this.result,
  });

  final int index;
  final LotteryGameType gameType;
  final bool hasSecondaryDraw;
  final GameCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final matchedSet = {
      ...result.matchedNumbers,
      ...result.secondaryMatchedNumbers,
    };
    final isWinner = result.isWinner;
    final label =
        (result.game.label != null && result.game.label!.trim().isNotEmpty)
        ? result.game.label!.trim()
        : 'Jogo ${index + 1}';

    final hitSummaryLabel = hasSecondaryDraw
        ? '1º: ${result.hitCount} · 2º: ${result.secondaryHitCount}'
        : '${result.hitCount} ${result.hitCount == 1 ? 'acerto' : 'acertos'}';

    final combinedCountsByHit = <int, int>{
      for (final entry in result.prizeBreakdown.countsByHit.entries)
        entry.key: entry.value,
    };
    final secondaryCounts = result.secondaryPrizeBreakdown?.countsByHit;
    if (secondaryCounts != null) {
      for (final entry in secondaryCounts.entries) {
        combinedCountsByHit[entry.key] =
            (combinedCountsByHit[entry.key] ?? 0) + entry.value;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _TonePill(
              label: hitSummaryLabel,
              backgroundColor: isWinner
                  ? colors.positiveContainer
                  : colors.subtleSurface,
              foregroundColor: isWinner
                  ? colors.onPositiveContainer
                  : colors.textMuted,
              borderColor: isWinner
                  ? colors.positive.withValues(alpha: 0.30)
                  : colors.border,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs + 2,
          runSpacing: AppSpacing.xs + 2,
          children: [
            for (final number in result.game.numbers)
              NumberBall(
                number: number,
                state: matchedSet.contains(number)
                    ? BallState.matched
                    : BallState.normal,
                size: 32,
              ),
          ],
        ),
        if (hasSecondaryDraw && result.secondaryMatchedNumbers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            'Acertos 2º sorteio: ${BrlFormatter.formatNumbers(result.secondaryMatchedNumbers)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
        if (isWinner) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            gameType == LotteryGameType.megaSena
                ? _formatBreakdown(
                    sena: result.prizeBreakdown.senaCount,
                    quina: result.prizeBreakdown.quinaCount,
                    quadra: result.prizeBreakdown.quadraCount,
                  )
                : _formatDynamicBreakdown(
                    gameType: gameType,
                    countsByHit: combinedCountsByHit,
                  ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.positive,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

class _PrizeSummarySection extends StatelessWidget {
  const _PrizeSummarySection({
    required this.ticket,
    required this.check,
  });

  final Ticket ticket;
  final TicketContestCheckResult check;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);

    if (!check.hasAnyWin) {
      return Text(
        'Sem prêmio neste concurso.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colors.textMuted,
        ),
      );
    }

    final breakdownText = ticket.gameType == LotteryGameType.megaSena
        ? _formatBreakdown(
            sena: check.totalSenas,
            quina: check.totalQuinas,
            quadra: check.totalQuadras,
          )
        : _formatDynamicBreakdown(
            gameType: ticket.gameType,
            countsByHit: check.totalCountsByHit,
          );
    final gross = check.grossPrize;
    final myShare = check.mySharePrize;
    final hasWarning =
        check.isPendingOfficialRateio || check.hasSenaAccumulatedWarning;
    final isSenaGame =
        ticket.gameType == LotteryGameType.megaSena ||
        ticket.gameType == LotteryGameType.duplaSena;

    final containerBg = hasWarning
        ? colors.warningContainer
        : colors.positiveContainer;
    final containerFg = hasWarning
        ? colors.onWarningContainer
        : colors.onPositiveContainer;
    final containerBorder = hasWarning
        ? colors.warning.withValues(alpha: 0.30)
        : colors.positive.withValues(alpha: 0.30);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: containerBg,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: containerBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                breakdownText,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: containerFg,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (gross != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Prêmio bruto: ${BrlFormatter.formatCurrency(gross)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: containerFg,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (ticket.isBolao && myShare != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Sua cota (${ticket.myShares}/${ticket.totalShares}): '
                    '${BrlFormatter.formatCurrency(myShare)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: containerFg,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        if (check.isPendingOfficialRateio) ...[
          const SizedBox(height: AppSpacing.sm),
          const AppBanner(
            tone: AppBannerTone.warning,
            icon: Icons.schedule,
            message: 'Rateio pendente: aguardando valores oficiais da Caixa.',
          ),
        ],
        if (check.hasSenaAccumulatedWarning) ...[
          const SizedBox(height: AppSpacing.sm),
          AppBanner(
            tone: AppBannerTone.warning,
            message: isSenaGame
                ? 'Sena acumulada: rateio zerado neste concurso. Confira o resultado oficial.'
                : 'Faixa principal acumulada: rateio zerado neste concurso. Confira o resultado oficial.',
          ),
        ],
      ],
    );
  }
}

class _TonePill extends StatelessWidget {
  const _TonePill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

String _formatBreakdown({
  required int sena,
  required int quina,
  required int quadra,
}) {
  final parts = <String>[
    if (sena > 0) '$sena ${sena == 1 ? 'Sena' : 'Senas'}',
    if (quina > 0) '$quina ${quina == 1 ? 'Quina' : 'Quinas'}',
    if (quadra > 0) '$quadra ${quadra == 1 ? 'Quadra' : 'Quadras'}',
  ];
  return parts.join(', ');
}

String _formatDynamicBreakdown({
  required LotteryGameType gameType,
  required Map<int, int> countsByHit,
}) {
  final parts = <String>[];
  for (final tier in gameType.spec.prizeTiers) {
    final count = countsByHit[tier.hitCount] ?? 0;
    if (count > 0) {
      parts.add('${count}x ${tier.label}');
    }
  }
  return parts.join(', ');
}
