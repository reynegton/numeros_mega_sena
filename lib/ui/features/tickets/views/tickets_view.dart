import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/ticket.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../view_models/tickets_view_model.dart';
import 'ticket_detail_view.dart';
import 'ticket_form_dialog.dart';

/// Tela de listagem, filtragem e gerenciamento dos bilhetes do usuário.
class TicketsView extends StatelessWidget {
  const TicketsView({
    super.key,
    required this.viewModel,
  });

  final TicketsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final tickets = viewModel.filteredTickets;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Meus Bilhetes'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => TicketFormDialog.show(
              context,
              viewModel: viewModel,
            ),
            icon: const Icon(Icons.add),
            label: const Text('Novo Bilhete'),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildFilterChip(
                      filter: TicketFilter.all,
                      label: 'Todos',
                    ),
                    _buildFilterChip(
                      filter: TicketFilter.single,
                      label: 'Avulso',
                    ),
                    _buildFilterChip(
                      filter: TicketFilter.teimosinha,
                      label: 'Teimosinha',
                    ),
                    _buildFilterChip(
                      filter: TicketFilter.bolao,
                      label: 'Bolão',
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _buildBody(context, tickets),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip({
    required TicketFilter filter,
    required String label,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: viewModel.activeFilter == filter,
      onSelected: (_) => viewModel.setFilter(filter),
    );
  }

  Widget _buildBody(BuildContext context, List<Ticket> tickets) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (tickets.isEmpty) {
      return _EmptyTicketsState(
        hasAnyTicket: viewModel.tickets.isNotEmpty,
        onNewTicket: () => TicketFormDialog.show(
          context,
          viewModel: viewModel,
        ),
        onClearFilter: () => viewModel.setFilter(TicketFilter.all),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: tickets.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final ticket = tickets[index];
        final statuses = viewModel.checkTicketForContests(ticket);
        return _TicketCard(
          ticket: ticket,
          statuses: statuses,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TicketDetailView(
                viewModel: viewModel,
                ticketId: ticket.id,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.ticket,
    required this.statuses,
    required this.onTap,
  });

  final Ticket ticket;
  final List<TicketContestStatus> statuses;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final contestRange = ticket.isTeimosinha
        ? '#${ticket.startContest}–#${ticket.endContest}'
        : '#${ticket.startContest}';
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!.trim()
        : 'Bilhete $contestRange';

    final statusSummary = _summarizeStatuses(ticket, statuses);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Concurso $contestRange • '
                          '${ticket.games.length} '
                          '${ticket.games.length == 1 ? 'jogo' : 'jogos'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        BrlFormatter.formatCurrency(ticket.amountPaid),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Pago',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (ticket.isTeimosinha)
                    _Badge(
                      label: 'Teimosinha (${ticket.contestCount}x)',
                      backgroundColor: colorScheme.secondaryContainer,
                      foregroundColor: colorScheme.onSecondaryContainer,
                    ),
                  if (ticket.isBolao)
                    _Badge(
                      label:
                          'Bolão ${ticket.myShares}/${ticket.totalShares} cotas',
                      backgroundColor: colorScheme.tertiaryContainer,
                      foregroundColor: colorScheme.onTertiaryContainer,
                    ),
                  _Badge(
                    label: statusSummary.label,
                    backgroundColor: statusSummary.isHighlight
                        ? colorScheme.primaryContainer
                        : statusSummary.isWarning
                        ? colorScheme.errorContainer
                        : colorScheme.surfaceContainerHighest,
                    foregroundColor: statusSummary.isHighlight
                        ? colorScheme.onPrimaryContainer
                        : statusSummary.isWarning
                        ? colorScheme.onErrorContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  _StatusSummary _summarizeStatuses(
    Ticket ticket,
    List<TicketContestStatus> statuses,
  ) {
    var checkedCount = 0;
    var hasAnyWin = false;
    var hasPendingRateio = false;
    var hasSenaAccumulated = false;
    var totalGrossPrize = 0.0;
    var totalMySharePrize = 0.0;
    var hasKnownPrize = false;

    for (final status in statuses) {
      final check = status.checkResult;
      if (check == null) continue;
      checkedCount++;
      if (check.hasAnyWin) hasAnyWin = true;
      if (check.isPendingOfficialRateio) hasPendingRateio = true;
      if (check.hasSenaAccumulatedWarning) hasSenaAccumulated = true;
      final gross = check.grossPrize;
      if (gross != null) {
        hasKnownPrize = true;
        totalGrossPrize += gross;
        totalMySharePrize += check.mySharePrize ?? gross;
      }
    }

    if (checkedCount == 0) {
      return const _StatusSummary(label: 'Aguardando sorteio');
    }

    if (hasAnyWin) {
      if (hasSenaAccumulated) {
        return const _StatusSummary(
          label: 'Sena acumulada',
          isWarning: true,
        );
      }
      if (hasPendingRateio) {
        return const _StatusSummary(
          label: 'Premiado • Rateio pendente',
          isHighlight: true,
        );
      }
      if (hasKnownPrize) {
        final prizeToShow = ticket.isBolao
            ? totalMySharePrize
            : totalGrossPrize;
        return _StatusSummary(
          label: 'Premiado: ${BrlFormatter.formatCurrency(prizeToShow)}',
          isHighlight: true,
        );
      }
      return const _StatusSummary(
        label: 'Premiado',
        isHighlight: true,
      );
    }

    if (checkedCount < statuses.length) {
      return _StatusSummary(
        label: 'Aguardando sorteio ($checkedCount/${statuses.length})',
      );
    }

    return const _StatusSummary(label: 'Sem prêmio');
  }
}

class _StatusSummary {
  const _StatusSummary({
    required this.label,
    this.isHighlight = false,
    this.isWarning = false,
  });

  final String label;
  final bool isHighlight;
  final bool isWarning;
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EmptyTicketsState extends StatelessWidget {
  const _EmptyTicketsState({
    required this.hasAnyTicket,
    required this.onNewTicket,
    required this.onClearFilter,
  });

  final bool hasAnyTicket;
  final VoidCallback onNewTicket;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              size: 48,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              hasAnyTicket
                  ? 'Nenhum bilhete para este filtro'
                  : 'Nenhum bilhete cadastrado',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyTicket
                  ? 'Altere o filtro para visualizar seus outros bilhetes.'
                  : 'Cadastre um bilhete avulso, Teimosinha ou Bolão para começar a conferir.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (hasAnyTicket)
              OutlinedButton(
                onPressed: onClearFilter,
                child: const Text('Mostrar todos'),
              )
            else
              FilledButton.icon(
                onPressed: onNewTicket,
                icon: const Icon(Icons.add),
                label: const Text('Novo Bilhete'),
              ),
          ],
        ),
      ),
    );
  }
}
