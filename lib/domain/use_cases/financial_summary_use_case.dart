import '../models/draw_result.dart';
import '../models/financial_summary.dart';
import '../models/lottery_game_type.dart';
import '../models/ticket.dart';
import 'check_ticket_use_case.dart';

/// Calcula o balanço financeiro consolidado considerando cotas de bolão, Teimosinha e múltiplas modalidades.
class FinancialSummaryUseCase {
  const FinancialSummaryUseCase({
    this.checkTicketUseCase = const CheckTicketUseCase(),
  });

  final CheckTicketUseCase checkTicketUseCase;

  FinancialSummary calculate({
    required List<Ticket> tickets,
    Map<int, DrawResult> drawsByContest = const {},
    Map<LotteryGameType, Map<int, DrawResult>>? drawsByGameType,
    Map<(LotteryGameType, int), DrawResult>? drawsByKey,
  }) {
    DrawResult? resolveDraw(LotteryGameType gameType, int contest) {
      if (drawsByKey != null) {
        return drawsByKey[(gameType, contest)];
      }
      if (drawsByGameType != null) {
        return drawsByGameType[gameType]?[contest];
      }
      final legacyDraw = drawsByContest[contest];
      if (legacyDraw != null && legacyDraw.gameType == gameType) {
        return legacyDraw;
      }
      return null;
    }

    return _calculateWithResolver(tickets: tickets, resolveDraw: resolveDraw);
  }

  /// Calcula o balanço financeiro usando mapa indexado por chave composta `(gameType, contestNumber)`.
  FinancialSummary calculateMultiLottery({
    required List<Ticket> tickets,
    required Map<(LotteryGameType, int), DrawResult> drawsByKey,
  }) {
    return calculate(tickets: tickets, drawsByKey: drawsByKey);
  }

  /// Agrupa os bilhetes por modalidade e retorna o resumo financeiro individual de cada uma.
  Map<LotteryGameType, FinancialSummary> calculateByGameType({
    required List<Ticket> tickets,
    Map<int, DrawResult> drawsByContest = const {},
    Map<LotteryGameType, Map<int, DrawResult>>? drawsByGameType,
    Map<(LotteryGameType, int), DrawResult>? drawsByKey,
  }) {
    final ticketsByGameType = <LotteryGameType, List<Ticket>>{};
    for (final ticket in tickets) {
      ticketsByGameType.putIfAbsent(ticket.gameType, () => []).add(ticket);
    }

    final summaries = <LotteryGameType, FinancialSummary>{};
    for (final gameType in LotteryGameType.values) {
      final group = ticketsByGameType[gameType];
      if (group == null || group.isEmpty) continue;
      summaries[gameType] = calculate(
        tickets: group,
        drawsByContest: drawsByContest,
        drawsByGameType: drawsByGameType,
        drawsByKey: drawsByKey,
      );
    }
    return Map.unmodifiable(summaries);
  }

  FinancialSummary _calculateWithResolver({
    required List<Ticket> tickets,
    required DrawResult? Function(LotteryGameType gameType, int contest)
    resolveDraw,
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
        final draw = resolveDraw(ticket.gameType, contest);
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
