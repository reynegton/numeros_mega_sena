import '../models/draw_result.dart';
import '../models/financial_summary.dart';
import '../models/ticket.dart';
import 'check_ticket_use_case.dart';

/// Calcula o balanço financeiro consolidado considerando cotas de bolão e Teimosinha.
class FinancialSummaryUseCase {
  const FinancialSummaryUseCase({
    this.checkTicketUseCase = const CheckTicketUseCase(),
  });

  final CheckTicketUseCase checkTicketUseCase;

  FinancialSummary calculate({
    required List<Ticket> tickets,
    required Map<int, DrawResult> drawsByContest,
  }) {
    var checkedContestsCount = 0;
    var pendingContestsCount = 0;
    var totalSpent = 0.0;
    var totalWon = 0.0;
    var totalSenas = 0;
    var totalQuinas = 0;
    var totalQuadras = 0;
    var pendingPrizeConfirmations = 0;

    for (final ticket in tickets) {
      totalSpent += ticket.amountPaid;

      for (final contest in ticket.coveredContests) {
        final draw = drawsByContest[contest];
        // Simulações nunca entram no balanço financeiro.
        if (draw == null || draw.isSimulation) {
          pendingContestsCount++;
          continue;
        }

        checkedContestsCount++;
        final result = checkTicketUseCase.checkTicketAgainstDraw(
          ticket: ticket,
          draw: draw,
        );

        totalSenas += result.totalSenas;
        totalQuinas += result.totalQuinas;
        totalQuadras += result.totalQuadras;

        if (result.isPendingOfficialRateio) {
          pendingPrizeConfirmations++;
        } else {
          totalWon += result.mySharePrize ?? 0.0;
        }
      }
    }

    final netBalance = totalWon - totalSpent;
    final roiPercent = totalSpent > 0 ? (netBalance / totalSpent) * 100.0 : null;

    return FinancialSummary(
      totalTickets: tickets.length,
      checkedContestsCount: checkedContestsCount,
      pendingContestsCount: pendingContestsCount,
      totalSpent: totalSpent,
      totalWon: totalWon,
      netBalance: netBalance,
      roiPercent: roiPercent,
      totalSenas: totalSenas,
      totalQuinas: totalQuinas,
      totalQuadras: totalQuadras,
      pendingPrizeConfirmations: pendingPrizeConfirmations,
    );
  }
}
