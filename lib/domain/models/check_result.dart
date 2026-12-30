import 'draw_result.dart';
import 'ticket.dart';

/// Detalhamento combinatório de prêmios de um jogo em um concurso.
class PrizeBreakdown {
  const PrizeBreakdown({
    this.senaCount = 0,
    this.quinaCount = 0,
    this.quadraCount = 0,
    this.grossPrize,
    this.senaAccumulatedWarning = false,
    this.countsByHit = const {},
  });

  final int senaCount;
  final int quinaCount;
  final int quadraCount;

  /// Quantidade de prêmios obtidos indexada por quantidade de acertos (`hitCount`),
  /// ex.: `{6: 1, 5: 6}` na Mega-Sena, `{15: 1}` na Lotofácil ou `{0: 1}` na Lotomania.
  final Map<int, int> countsByHit;

  /// Valor bruto do prêmio no jogo; `null` quando o sorteio não possui rateio informado.
  final double? grossPrize;

  /// Verdadeiro quando o jogo fez a faixa principal em concurso acumulado (rateio zerado / 0 ganhadores).
  final bool senaAccumulatedWarning;

  bool get isWinner =>
      senaCount > 0 ||
      quinaCount > 0 ||
      quadraCount > 0 ||
      countsByHit.values.any((count) => count > 0);
}

/// Resultado da conferência de um único jogo contra um sorteio.
class GameCheckResult {
  GameCheckResult({
    required this.game,
    required List<int> matchedNumbers,
    required this.prizeBreakdown,
    List<int> secondaryMatchedNumbers = const [],
    this.secondaryPrizeBreakdown,
  }) : matchedNumbers = List.unmodifiable(List<int>.from(matchedNumbers)..sort()),
       secondaryMatchedNumbers = List.unmodifiable(
         List<int>.from(secondaryMatchedNumbers)..sort(),
       );

  final TicketGame game;
  final List<int> matchedNumbers;
  final PrizeBreakdown prizeBreakdown;

  /// Dezenas acertadas no 2º sorteio (aplicável à Dupla Sena).
  final List<int> secondaryMatchedNumbers;

  /// Detalhamento combinatório de prêmios no 2º sorteio (aplicável à Dupla Sena).
  final PrizeBreakdown? secondaryPrizeBreakdown;

  int get hitCount => matchedNumbers.length;

  int get secondaryHitCount => secondaryMatchedNumbers.length;

  bool get isWinner =>
      prizeBreakdown.isWinner || (secondaryPrizeBreakdown?.isWinner ?? false);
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

  int get totalSenas => gameResults.fold(
    0,
    (sum, result) =>
        sum +
        result.prizeBreakdown.senaCount +
        (result.secondaryPrizeBreakdown?.senaCount ?? 0),
  );

  int get totalQuinas => gameResults.fold(
    0,
    (sum, result) =>
        sum +
        result.prizeBreakdown.quinaCount +
        (result.secondaryPrizeBreakdown?.quinaCount ?? 0),
  );

  int get totalQuadras => gameResults.fold(
    0,
    (sum, result) =>
        sum +
        result.prizeBreakdown.quadraCount +
        (result.secondaryPrizeBreakdown?.quadraCount ?? 0),
  );

  /// Soma consolidada de prêmios por `hitCount` em todos os jogos (1º e 2º sorteios).
  Map<int, int> get totalCountsByHit {
    final totals = <int, int>{};
    for (final result in gameResults) {
      for (final entry in result.prizeBreakdown.countsByHit.entries) {
        totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
      }
      final secondary = result.secondaryPrizeBreakdown;
      if (secondary != null) {
        for (final entry in secondary.countsByHit.entries) {
          totals[entry.key] = (totals[entry.key] ?? 0) + entry.value;
        }
      }
    }
    return Map.unmodifiable(totals);
  }

  bool get hasAnyWin => gameResults.any((result) => result.isWinner);

  double? get grossPrize {
    if (!drawResult.hasPrizeBreakdown) return null;
    return gameResults.fold<double>(
      0.0,
      (sum, result) =>
          sum +
          (result.prizeBreakdown.grossPrize ?? 0.0) +
          (result.secondaryPrizeBreakdown?.grossPrize ?? 0.0),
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

  bool get hasSenaAccumulatedWarning => gameResults.any(
    (result) =>
        result.prizeBreakdown.senaAccumulatedWarning ||
        (result.secondaryPrizeBreakdown?.senaAccumulatedWarning ?? false),
  );
}
