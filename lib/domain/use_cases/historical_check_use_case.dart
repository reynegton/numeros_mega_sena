import '../models/check_result.dart';
import '../models/draw_result.dart';
import '../models/lottery_game_type.dart';
import '../models/ticket.dart';
import 'prize_calculator.dart';

/// Registro de um concurso histórico onde a aposta obteve ao menos uma faixa premiada.
class HistoricalMatch {
  HistoricalMatch({
    required this.draw,
    required List<int> matchedNumbers,
    required this.prizeBreakdown,
    List<int> secondaryMatchedNumbers = const [],
    this.secondaryPrizeBreakdown,
  }) : matchedNumbers = List.unmodifiable(List<int>.from(matchedNumbers)..sort()),
       secondaryMatchedNumbers = List.unmodifiable(
         List<int>.from(secondaryMatchedNumbers)..sort(),
       );

  final DrawResult draw;
  final List<int> matchedNumbers;
  final PrizeBreakdown prizeBreakdown;
  final List<int> secondaryMatchedNumbers;
  final PrizeBreakdown? secondaryPrizeBreakdown;

  int get hitCount => matchedNumbers.length;

  int get secondaryHitCount => secondaryMatchedNumbers.length;
}

/// Relatório consolidado da conferência de uma aposta contra o histórico de sorteios.
class HistoricalCheckReport {
  HistoricalCheckReport({
    this.gameType = LotteryGameType.megaSena,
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
    Map<int, int> drawsByHitCount = const {},
    Map<int, int> prizesByHitCount = const {},
  }) : betNumbers = List.unmodifiable(betNumbers),
       winningMatches = List.unmodifiable(winningMatches),
       drawsByHitCount = Map.unmodifiable(drawsByHitCount),
       prizesByHitCount = Map.unmodifiable(prizesByHitCount);

  final LotteryGameType gameType;
  final List<int> betNumbers;
  final int totalDrawsChecked;
  final int totalSenaDraws;
  final int totalQuinaDraws;
  final int totalQuadraDraws;
  final int totalSenaPrizes;
  final int totalQuinaPrizes;
  final int totalQuadraPrizes;
  final int bestHitCount;
  final Map<int, int> drawsByHitCount;
  final Map<int, int> prizesByHitCount;

  /// Concursos premiados ordenados do mais recente para o mais antigo.
  final List<HistoricalMatch> winningMatches;
}

/// Confere rapidamente uma aposta contra milhares de sorteios históricos
/// usando 4 máscaras de 30 bits (`m0..m3`), cobrindo inteiros `0..119`
/// (portável em 32/64-bit e Web).
class HistoricalCheckUseCase {
  const HistoricalCheckUseCase({
    this.prizeCalculator = const PrizeCalculator(),
  });

  final PrizeCalculator prizeCalculator;

  HistoricalCheckReport checkAgainstHistory({
    required List<int> betNumbers,
    required List<DrawResult> history,
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final spec = gameType.spec;
    final normalizedBet = TicketGame.normalizeNumbers(
      betNumbers,
      gameType: gameType,
    );
    final betSize = normalizedBet.length;
    final betMask = _toQuadBitMask(normalizedBet);
    final winningHitCounts = spec.prizeTiers.map((t) => t.hitCount).toSet();
    final isSenaGame =
        gameType == LotteryGameType.megaSena ||
        gameType == LotteryGameType.duplaSena;

    var totalDrawsChecked = 0;
    var totalSenaDraws = 0;
    var totalQuinaDraws = 0;
    var totalQuadraDraws = 0;
    var totalSenaPrizes = 0;
    var totalQuinaPrizes = 0;
    var totalQuadraPrizes = 0;
    var bestHitCount = 0;
    final drawsByHitCount = <int, int>{};
    final prizesByHitCount = <int, int>{};
    final winningMatches = <HistoricalMatch>[];

    for (final draw in history) {
      if (draw.isSimulation || draw.gameType != gameType) continue;
      totalDrawsChecked++;

      final drawMask = _toQuadBitMask(draw.numbers);
      final overlap0 = betMask.m0 & drawMask.m0;
      final overlap1 = betMask.m1 & drawMask.m1;
      final overlap2 = betMask.m2 & drawMask.m2;
      final overlap3 = betMask.m3 & drawMask.m3;
      final hitCount =
          _popCount30(overlap0) +
          _popCount30(overlap1) +
          _popCount30(overlap2) +
          _popCount30(overlap3);

      if (hitCount > bestHitCount) {
        bestHitCount = hitCount;
      }

      final isPrimaryWinner = winningHitCounts.contains(hitCount);

      int? secondaryHitCount;
      ({int m0, int m1, int m2, int m3})? secondaryOverlap;
      var isSecondaryWinner = false;

      final secondaryNumbers = draw.secondaryNumbers;
      if (spec.hasSecondaryDraw && secondaryNumbers != null) {
        final secMask = _toQuadBitMask(secondaryNumbers);
        final secO0 = betMask.m0 & secMask.m0;
        final secO1 = betMask.m1 & secMask.m1;
        final secO2 = betMask.m2 & secMask.m2;
        final secO3 = betMask.m3 & secMask.m3;
        final secHits =
            _popCount30(secO0) +
            _popCount30(secO1) +
            _popCount30(secO2) +
            _popCount30(secO3);

        secondaryHitCount = secHits;
        secondaryOverlap = (m0: secO0, m1: secO1, m2: secO2, m3: secO3);
        if (secHits > bestHitCount) {
          bestHitCount = secHits;
        }
        isSecondaryWinner = winningHitCounts.contains(secHits);
      }

      if (!isPrimaryWinner && !isSecondaryWinner) continue;

      final matched = _extractNumbers(overlap0, overlap1, overlap2, overlap3);
      final breakdown = prizeCalculator.calculateGamePrize(
        betSize: betSize,
        hitCount: hitCount,
        draw: draw,
      );

      var secondaryMatched = const <int>[];
      PrizeBreakdown? secondaryBreakdown;
      if (secondaryHitCount != null && secondaryOverlap != null) {
        secondaryMatched = _extractNumbers(
          secondaryOverlap.m0,
          secondaryOverlap.m1,
          secondaryOverlap.m2,
          secondaryOverlap.m3,
        );
        secondaryBreakdown = prizeCalculator.calculateGamePrize(
          betSize: betSize,
          hitCount: secondaryHitCount,
          draw: draw,
          useSecondaryDraw: true,
        );
      }

      if (isPrimaryWinner) {
        drawsByHitCount[hitCount] = (drawsByHitCount[hitCount] ?? 0) + 1;
      }
      if (isSecondaryWinner && secondaryHitCount != null) {
        drawsByHitCount[secondaryHitCount] =
            (drawsByHitCount[secondaryHitCount] ?? 0) + 1;
      }

      for (final entry in breakdown.countsByHit.entries) {
        prizesByHitCount[entry.key] =
            (prizesByHitCount[entry.key] ?? 0) + entry.value;
      }
      if (secondaryBreakdown != null) {
        for (final entry in secondaryBreakdown.countsByHit.entries) {
          prizesByHitCount[entry.key] =
              (prizesByHitCount[entry.key] ?? 0) + entry.value;
        }
      }

      if (isSenaGame) {
        if (hitCount == 6 || secondaryHitCount == 6) {
          totalSenaDraws++;
        }
        if (hitCount == 5 || secondaryHitCount == 5) {
          totalQuinaDraws++;
        }
        if (hitCount == 4 || secondaryHitCount == 4) {
          totalQuadraDraws++;
        }
      }

      totalSenaPrizes +=
          breakdown.senaCount + (secondaryBreakdown?.senaCount ?? 0);
      totalQuinaPrizes +=
          breakdown.quinaCount + (secondaryBreakdown?.quinaCount ?? 0);
      totalQuadraPrizes +=
          breakdown.quadraCount + (secondaryBreakdown?.quadraCount ?? 0);

      winningMatches.add(
        HistoricalMatch(
          draw: draw,
          matchedNumbers: matched,
          prizeBreakdown: breakdown,
          secondaryMatchedNumbers: secondaryMatched,
          secondaryPrizeBreakdown: secondaryBreakdown,
        ),
      );
    }

    winningMatches.sort(
      (a, b) => b.draw.contestNumber.compareTo(a.draw.contestNumber),
    );

    return HistoricalCheckReport(
      gameType: gameType,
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
      drawsByHitCount: drawsByHitCount,
      prizesByHitCount: prizesByHitCount,
    );
  }

  ({int m0, int m1, int m2, int m3}) _toQuadBitMask(List<int> numbers) {
    var m0 = 0;
    var m1 = 0;
    var m2 = 0;
    var m3 = 0;
    for (final number in numbers) {
      if (number < 30) {
        m0 |= 1 << number;
      } else if (number < 60) {
        m1 |= 1 << (number - 30);
      } else if (number < 90) {
        m2 |= 1 << (number - 60);
      } else {
        m3 |= 1 << (number - 90);
      }
    }
    return (m0: m0, m1: m1, m2: m2, m3: m3);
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

  List<int> _extractNumbers(int m0, int m1, int m2, int m3) {
    final numbers = <int>[];
    for (var bit = 0; bit < 30; bit++) {
      if ((m0 & (1 << bit)) != 0) {
        numbers.add(bit);
      }
    }
    for (var bit = 0; bit < 30; bit++) {
      if ((m1 & (1 << bit)) != 0) {
        numbers.add(bit + 30);
      }
    }
    for (var bit = 0; bit < 30; bit++) {
      if ((m2 & (1 << bit)) != 0) {
        numbers.add(bit + 60);
      }
    }
    for (var bit = 0; bit < 30; bit++) {
      if ((m3 & (1 << bit)) != 0) {
        numbers.add(bit + 90);
      }
    }
    return numbers;
  }
}
