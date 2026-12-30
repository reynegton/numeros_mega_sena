import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/models/ticket.dart';
import '../../../core/formatters/brl_formatter.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/lottery_selector.dart';
import '../../../core/widgets/page_scaffold.dart';
import '../view_models/tickets_view_model.dart';
import 'ticket_detail_view.dart';
import 'ticket_form_dialog.dart';

/// Tela de listagem, filtragem e gerenciamento dos bilhetes do usuário.
class TicketsView extends StatelessWidget {
  const TicketsView({
    super.key,
    required this.viewModel,
  });

  static const double _desktopActionBreakpoint = 600;

  final TicketsViewModel viewModel;

  void _openCreateDialog(BuildContext context) {
    TicketFormDialog.show(
      context,
      viewModel: viewModel,
    );
  }

  String _buildSubtitle() {
    if (viewModel.isLoading) {
      return 'Carregando bilhetes...';
    }
    final total = viewModel.tickets.length;
    if (total == 0) {
      return 'Acompanhe apostas avulsas, teimosinhas e bolões.';
    }
    final filtered = viewModel.filteredTickets.length;
    if (viewModel.activeFilter == TicketFilter.all &&
        viewModel.activeGameTypeFilter == null) {
      return '$total ${total == 1 ? 'bilhete cadastrado' : 'bilhetes cadastrados'}';
    }
    return '$filtered de $total ${total == 1 ? 'bilhete' : 'bilhetes'} no filtro atual';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final tickets = viewModel.filteredTickets;
        final hasAnyTicket = viewModel.tickets.isNotEmpty;
        final showHeaderAction =
            !viewModel.isLoading && (tickets.isNotEmpty || hasAnyTicket);
        final showMobileFab = !viewModel.isLoading && tickets.isNotEmpty;

        return LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final isDesktop = availableWidth >= _desktopActionBreakpoint;

            return Scaffold(
              backgroundColor: colors.canvas,
              floatingActionButton: (!isDesktop && showMobileFab)
                  ? FloatingActionButton.extended(
                      onPressed: () => _openCreateDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Novo Bilhete'),
                    )
                  : null,
              body: PageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeader(
                      title: 'Meus Bilhetes',
                      subtitle: _buildSubtitle(),
                      trailing: (isDesktop && showHeaderAction)
                          ? FilledButton.icon(
                              onPressed: () => _openCreateDialog(context),
                              icon: const Icon(Icons.add),
                              label: const Text('Novo Bilhete'),
                            )
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LotteryFilterBar(
                      key: const Key('tickets_lottery_filter'),
                      selected: viewModel.activeGameTypeFilter,
                      onSelected: viewModel.setGameTypeFilter,
                      includeAll: true,
                      allLabel: 'Todas',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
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
                    const SizedBox(height: AppSpacing.lg),
                    Expanded(
                      child: _buildBody(
                        context,
                        tickets,
                        hasAnyTicket: hasAnyTicket,
                        isDesktop: isDesktop,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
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

  Widget _buildBody(
    BuildContext context,
    List<Ticket> tickets, {
    required bool hasAnyTicket,
    required bool isDesktop,
  }) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (tickets.isEmpty) {
      return _EmptyTicketsState(
        hasAnyTicket: hasAnyTicket,
        showCreateAction: !hasAnyTicket || !isDesktop,
        onNewTicket: () => _openCreateDialog(context),
        onClearFilter: () {
          viewModel.setFilter(TicketFilter.all);
          viewModel.setGameTypeFilter(null);
        },
      );
    }

    return ListView.separated(
      padding: EdgeInsets.only(bottom: isDesktop ? AppSpacing.lg : 88),
      itemCount: tickets.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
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
    final colors = AppColors.of(context);
    final contestRange = ticket.isTeimosinha
        ? '#${ticket.startContest}–#${ticket.endContest}'
        : '#${ticket.startContest}';
    final title = (ticket.title != null && ticket.title!.trim().isNotEmpty)
        ? ticket.title!.trim()
        : 'Bilhete $contestRange';

    final statusSummary = _summarizeStatuses(ticket, statuses);

    final (statusBg, statusFg, statusBorder) = switch (statusSummary.tone) {
      _StatusTone.win => (
        colors.positiveContainer,
        colors.onPositiveContainer,
        colors.positive.withValues(alpha: 0.30),
      ),
      _StatusTone.warning => (
        colors.warningContainer,
        colors.onWarningContainer,
        colors.warning.withValues(alpha: 0.35),
      ),
      _StatusTone.neutral => (
        colors.subtleSurface,
        colors.textMuted,
        colors.border,
      ),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: colors.subtleSurface,
                border: Border(
                  bottom: BorderSide(color: colors.border),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Concurso $contestRange • '
                      '${ticket.games.length} '
                      '${ticket.games.length == 1 ? 'jogo' : 'jogos'}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  LotteryModalityBadge(gameType: ticket.gameType),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            BrlFormatter.formatCurrency(ticket.amountPaid),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            'Pago',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs + 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (ticket.isTeimosinha)
                        _Badge(
                          label: 'Teimosinha (${ticket.contestCount}x)',
                          backgroundColor: colors.manualContainer,
                          foregroundColor: colors.onManualContainer,
                          borderColor: colors.manual.withValues(alpha: 0.25),
                        ),
                      if (ticket.isBolao)
                        _Badge(
                          label:
                              'Bolão ${ticket.myShares}/${ticket.totalShares} cotas',
                          backgroundColor: colors.subtleSurface,
                          foregroundColor: colorScheme.onSurface,
                          borderColor: colors.border,
                        ),
                      _Badge(
                        label: statusSummary.label,
                        backgroundColor: statusBg,
                        foregroundColor: statusFg,
                        borderColor: statusBorder,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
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
        final isSenaGame =
            ticket.gameType == LotteryGameType.megaSena ||
            ticket.gameType == LotteryGameType.duplaSena;
        return _StatusSummary(
          label: isSenaGame ? 'Sena acumulada' : 'Faixa principal acumulada',
          tone: _StatusTone.warning,
        );
      }
      if (hasPendingRateio) {
        return const _StatusSummary(
          label: 'Premiado • Rateio pendente',
          tone: _StatusTone.warning,
        );
      }
      if (hasKnownPrize) {
        final prizeToShow = ticket.isBolao
            ? totalMySharePrize
            : totalGrossPrize;
        return _StatusSummary(
          label: 'Premiado: ${BrlFormatter.formatCurrency(prizeToShow)}',
          tone: _StatusTone.win,
        );
      }
      return const _StatusSummary(
        label: 'Premiado',
        tone: _StatusTone.win,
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

enum _StatusTone { neutral, win, warning }

class _StatusSummary {
  const _StatusSummary({
    required this.label,
    this.tone = _StatusTone.neutral,
  });

  final String label;
  final _StatusTone tone;
}

class _Badge extends StatelessWidget {
  const _Badge({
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

class _EmptyTicketsState extends StatelessWidget {
  const _EmptyTicketsState({
    required this.hasAnyTicket,
    required this.showCreateAction,
    required this.onNewTicket,
    required this.onClearFilter,
  });

  final bool hasAnyTicket;
  final bool showCreateAction;
  final VoidCallback onNewTicket;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) {
    final Widget action;
    if (hasAnyTicket) {
      action = showCreateAction
          ? Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                OutlinedButton(
                  onPressed: onClearFilter,
                  child: const Text('Mostrar todos'),
                ),
                FilledButton.icon(
                  onPressed: onNewTicket,
                  icon: const Icon(Icons.add),
                  label: const Text('Novo Bilhete'),
                ),
              ],
            )
          : OutlinedButton(
              onPressed: onClearFilter,
              child: const Text('Mostrar todos'),
            );
    } else {
      action = FilledButton.icon(
        onPressed: onNewTicket,
        icon: const Icon(Icons.add),
        label: const Text('Novo Bilhete'),
      );
    }

    return AppEmptyState(
      icon: Icons.confirmation_number_outlined,
      title: hasAnyTicket
          ? 'Nenhum bilhete para este filtro'
          : 'Nenhum bilhete cadastrado',
      description: hasAnyTicket
          ? 'Altere o filtro para visualizar seus outros bilhetes.'
          : 'Cadastre um bilhete avulso, Teimosinha ou Bolão para começar a conferir.',
      action: action,
    );
  }
}
