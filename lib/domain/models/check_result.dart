import 'draw_result.dart';
import 'ticket.dart';

/// Detalhamento combinatório de prêmios de um jogo em um concurso.
class PrizeBreakdown {
  const PrizeBreakdown({
    required this.senaCount,
    required this.quinaCount,
    required this.quadraCount,
    required this.grossPrize,
    required this.senaAccumulatedWarning,
  });

  final int senaCount;
  final int quinaCount;
  final int quadraCount;

  /// Valor bruto do prêmio no jogo; `null` quando o sorteio não possui rateio informado.
  final double? grossPrize;

  /// Verdadeiro quando o jogo fez Sena em concurso acumulado (rateio zerado / 0 ganhadores).
  final bool senaAccumulatedWarning;

  bool get isWinner => senaCount > 0 || quinaCount > 0 || quadraCount > 0;
}

/// Resultado da conferência de um único jogo contra um sorteio.
class GameCheckResult {
  GameCheckResult({
    required this.game,
    required List<int> matchedNumbers,
    required this.prizeBreakdown,
  }) : matchedNumbers = List.unmodifiable(List<int>.from(matchedNumbers)..sort());

  final TicketGame game;
  final List<int> matchedNumbers;
  final PrizeBreakdown prizeBreakdown;

  int get hitCount => matchedNumbers.length;
}

/// Resultado consolidado da conferência de um bilhete em um concurso específico.
class TicketContestCheckResult {
  TicketContestCheckResult({
    required this.ticket,
    required this.drawResult,
    required List<GameCheckResult> gameResults,
  }) : gameResults = List.unmodifiable(gameResults);

  final Ticket ticket;
  final DrawResult drawResult;
  final List<GameCheckResult> gameResults;

  int get totalSenas =>
      gameResults.fold(0, (sum, result) => sum + result.prizeBreakdown.senaCount);

  int get totalQuinas => gameResults.fold(
    0,
    (sum, result) => sum + result.prizeBreakdown.quinaCount,
  );

  int get totalQuadras => gameResults.fold(
    0,
    (sum, result) => sum + result.prizeBreakdown.quadraCount,
  );

  bool get hasAnyWin => totalSenas > 0 || totalQuinas > 0 || totalQuadras > 0;

  double? get grossPrize {
    if (!drawResult.hasPrizeBreakdown) return null;
    return gameResults.fold<double>(
      0.0,
      (sum, result) => sum + (result.prizeBreakdown.grossPrize ?? 0.0),
    );
  }

  double? get mySharePrize {
    final gross = grossPrize;
    if (gross == null) return null;
    return gross * ticket.shareRatio;
  }

  /// Verdadeiro quando houve prêmio, mas o sorteio ainda não possui rateio oficial.
  bool get isPendingOfficialRateio =>
      hasAnyWin && !drawResult.hasPrizeBreakdown;

  bool get hasSenaAccumulatedWarning =>
      gameResults.any((result) => result.prizeBreakdown.senaAccumulatedWarning);
}
