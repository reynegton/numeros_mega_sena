import '../models/check_result.dart';
import '../models/draw_result.dart';
import '../models/ticket.dart';
import 'prize_calculator.dart';

/// Registro de um concurso histórico onde a aposta obteve ao menos uma Quadra.
class HistoricalMatch {
  HistoricalMatch({
    required this.draw,
    required List<int> matchedNumbers,
    required this.prizeBreakdown,
  }) : matchedNumbers = List.unmodifiable(List<int>.from(matchedNumbers)..sort());

  final DrawResult draw;
  final List<int> matchedNumbers;
  final PrizeBreakdown prizeBreakdown;

  int get hitCount => matchedNumbers.length;
}

/// Relatório consolidado da conferência de uma aposta contra o histórico de sorteios.
class HistoricalCheckReport {
  HistoricalCheckReport({
    required List<int> betNumbers,
    required this.totalDrawsChecked,
    required this.totalSenaDraws,
    required this.totalQuinaDraws,
    required this.totalQuadraDraws,
    required this.totalSenaPrizes,
    required this.totalQuinaPrizes,
    required this.totalQuadraPrizes,
    required this.bestHitCount,
    required List<HistoricalMatch> winningMatches,
  }) : betNumbers = List.unmodifiable(betNumbers),
       winningMatches = List.unmodifiable(winningMatches);

  final List<int> betNumbers;
  final int totalDrawsChecked;
  final int totalSenaDraws;
  final int totalQuinaDraws;
  final int totalQuadraDraws;
  final int totalSenaPrizes;
  final int totalQuinaPrizes;
  final int totalQuadraPrizes;
  final int bestHitCount;

  /// Concursos premiados ordenados do mais recente para o mais antigo.
  final List<HistoricalMatch> winningMatches;
}

/// Confere rapidamente uma aposta (6..20 dezenas) contra milhares de sorteios históricos
/// usando máscara dupla de 30 bits (portável em 32/64-bit e Web).
class HistoricalCheckUseCase {
  const HistoricalCheckUseCase({
    this.prizeCalculator = const PrizeCalculator(),
  });

  final PrizeCalculator prizeCalculator;

  HistoricalCheckReport checkAgainstHistory({
    required List<int> betNumbers,
    required List<DrawResult> history,
  }) {
    final normalizedBet = TicketGame.normalizeNumbers(betNumbers);
    final betSize = normalizedBet.length;
    final betMask = _toDualBitMask(normalizedBet);

    var totalDrawsChecked = 0;
    var totalSenaDraws = 0;
    var totalQuinaDraws = 0;
    var totalQuadraDraws = 0;
    var totalSenaPrizes = 0;
    var totalQuinaPrizes = 0;
    var totalQuadraPrizes = 0;
    var bestHitCount = 0;
    final winningMatches = <HistoricalMatch>[];

    for (final draw in history) {
      if (draw.isSimulation) continue;
      totalDrawsChecked++;

      final drawMask = _toDualBitMask(draw.numbers);
      final lowOverlap = betMask.low & drawMask.low;
      final highOverlap = betMask.high & drawMask.high;
      final hitCount = _popCount30(lowOverlap) + _popCount30(highOverlap);

      if (hitCount > bestHitCount) {
        bestHitCount = hitCount;
      }

      if (hitCount < 4) continue;

      final matched = _extractNumbers(lowOverlap, highOverlap);
      final breakdown = prizeCalculator.calculateGamePrize(
        betSize: betSize,
        hitCount: hitCount,
        draw: draw,
      );

      if (hitCount == 6) {
        totalSenaDraws++;
      } else if (hitCount == 5) {
        totalQuinaDraws++;
      } else {
        totalQuadraDraws++;
      }

      totalSenaPrizes += breakdown.senaCount;
      totalQuinaPrizes += breakdown.quinaCount;
      totalQuadraPrizes += breakdown.quadraCount;

      winningMatches.add(
        HistoricalMatch(
          draw: draw,
          matchedNumbers: matched,
          prizeBreakdown: breakdown,
        ),
      );
    }

    winningMatches.sort(
      (a, b) => b.draw.contestNumber.compareTo(a.draw.contestNumber),
    );

    return HistoricalCheckReport(
      betNumbers: normalizedBet,
      totalDrawsChecked: totalDrawsChecked,
      totalSenaDraws: totalSenaDraws,
      totalQuinaDraws: totalQuinaDraws,
      totalQuadraDraws: totalQuadraDraws,
      totalSenaPrizes: totalSenaPrizes,
      totalQuinaPrizes: totalQuinaPrizes,
      totalQuadraPrizes: totalQuadraPrizes,
      bestHitCount: bestHitCount,
      winningMatches: winningMatches,
    );
  }

  ({int low, int high}) _toDualBitMask(List<int> numbers) {
    var low = 0;
    var high = 0;
    for (final number in numbers) {
      if (number <= 30) {
        low |= 1 << (number - 1);
      } else {
        high |= 1 << (number - 31);
      }
    }
    return (low: low, high: high);
  }

  int _popCount30(int mask) {
    var value = mask;
    var count = 0;
    while (value != 0) {
      value &= value - 1;
      count++;
    }
    return count;
  }

  List<int> _extractNumbers(int lowMask, int highMask) {
    final numbers = <int>[];
    for (var bit = 0; bit < 30; bit++) {
      if ((lowMask & (1 << bit)) != 0) {
        numbers.add(bit + 1);
      }
    }
    for (var bit = 0; bit < 30; bit++) {
      if ((highMask & (1 << bit)) != 0) {
        numbers.add(bit + 31);
      }
    }
    return numbers;
  }
}
