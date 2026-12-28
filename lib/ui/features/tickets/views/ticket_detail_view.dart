import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/ticket.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/widgets/number_ball.dart';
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
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final ticket = viewModel.findTicketById(ticketId);
        if (ticket == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Bilhete')),
            body: const Center(
              child: Text('Bilhete não encontrado.'),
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

        return Scaffold(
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
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(ticket: ticket, contestRange: contestRange),
              const SizedBox(height: 16),
              Text(
                'Conferência por concurso',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              for (final status in statuses) ...[
                _ContestCheckCard(
                  ticket: ticket,
                  status: status,
                ),
                const SizedBox(height: 12),
              ],
            ],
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

    final typeLabel = switch ((ticket.isTeimosinha, ticket.isBolao)) {
      (true, true) => 'Teimosinha + Bolão',
      (true, false) => 'Teimosinha (${ticket.contestCount} concursos)',
      (false, true) => 'Bolão',
      (false, false) => 'Avulso',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Chip(
                  label: Text(typeLabel),
                  visualDensity: VisualDensity.compact,
                ),
                if (ticket.isBolao)
                  Chip(
                    label: Text(
                      '${ticket.myShares}/${ticket.totalShares} cotas',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _InfoItem(
                    label: 'Concursos',
                    value: contestRange,
                  ),
                ),
                Expanded(
                  child: _InfoItem(
                    label: 'Valor pago',
                    value: BrlFormatter.formatCurrency(ticket.amountPaid),
                  ),
                ),
                Expanded(
                  child: _InfoItem(
                    label: 'Jogos',
                    value: '${ticket.games.length}',
                  ),
                ),
              ],
            ),
            if (ticket.notes != null && ticket.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                ticket.notes!.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ContestCheckCard extends StatelessWidget {
  const _ContestCheckCard({
    required this.ticket,
    required this.status,
  });

  final Ticket ticket;
  final TicketContestStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final draw = status.drawResult;
    final check = status.checkResult;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Concurso #${status.contestNumber}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (draw?.drawDate != null)
                  Text(
                    BrlFormatter.formatDate(draw!.drawDate),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            if (draw != null && draw.source == DrawSource.manual) ...[
              const SizedBox(height: 6),
              Text(
                'Resultado manual provisório',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.tertiary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (draw == null || check == null)
              Row(
                children: [
                  Icon(
                    Icons.hourglass_empty,
                    size: 18,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Aguardando sorteio',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              )
            else ...[
              Text(
                'Dezenas sorteadas',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final number in draw.numbers)
                    NumberBall(
                      number: number,
                      state: BallState.drawn,
                      size: 32,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < check.gameResults.length; i++) ...[
                _GameResultRow(
                  index: i,
                  result: check.gameResults[i],
                ),
                if (i < check.gameResults.length - 1) const Divider(height: 20),
              ],
              const Divider(height: 24),
              _PrizeSummarySection(ticket: ticket, check: check),
            ],
          ],
        ),
      ),
    );
  }
}

class _GameResultRow extends StatelessWidget {
  const _GameResultRow({
    required this.index,
    required this.result,
  });

  final int index;
  final GameCheckResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchedSet = result.matchedNumbers.toSet();
    final label =
        (result.game.label != null && result.game.label!.trim().isNotEmpty)
        ? result.game.label!.trim()
        : 'Jogo ${index + 1}';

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
            Text(
              '${result.hitCount} ${result.hitCount == 1 ? 'acerto' : 'acertos'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: result.prizeBreakdown.isWinner
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: result.prizeBreakdown.isWinner
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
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
        if (result.prizeBreakdown.isWinner) ...[
          const SizedBox(height: 6),
          Text(
            _formatBreakdown(
              sena: result.prizeBreakdown.senaCount,
              quina: result.prizeBreakdown.quinaCount,
              quadra: result.prizeBreakdown.quadraCount,
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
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
    final colorScheme = theme.colorScheme;

    if (!check.hasAnyWin) {
      return Text(
        'Sem prêmio neste concurso.',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    final breakdownText = _formatBreakdown(
      sena: check.totalSenas,
      quina: check.totalQuinas,
      quadra: check.totalQuadras,
    );
    final gross = check.grossPrize;
    final myShare = check.mySharePrize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          breakdownText,
          style: theme.textTheme.titleSmall?.copyWith(
            color: colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (gross != null) ...[
          const SizedBox(height: 4),
          Text(
            'Prêmio bruto: ${BrlFormatter.formatCurrency(gross)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (ticket.isBolao && myShare != null)
            Text(
              'Sua cota (${ticket.myShares}/${ticket.totalShares}): '
              '${BrlFormatter.formatCurrency(myShare)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
        if (check.isPendingOfficialRateio) ...[
          const SizedBox(height: 8),
          _WarningBanner(
            icon: Icons.schedule,
            text: 'Rateio pendente: aguardando valores oficiais da Caixa.',
          ),
        ],
        if (check.hasSenaAccumulatedWarning) ...[
          const SizedBox(height: 8),
          _WarningBanner(
            icon: Icons.warning_amber_rounded,
            text:
                'Sena acumulada: rateio zerado neste concurso. Confira o resultado oficial.',
          ),
        ],
      ],
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorScheme.error.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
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
