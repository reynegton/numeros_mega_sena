import '../models/check_result.dart';
import '../models/draw_result.dart';

/// Regras matemáticas oficiais de custo e premiação combinatória da Mega-Sena.
class PrizeCalculator {
  const PrizeCalculator();

  static const double defaultSimpleBetPrice = 6.0;
  static const int minNumbers = 6;
  static const int maxNumbers = 20;
  static const int minBall = 1;
  static const int maxBall = 60;
  static const List<int> teimosinhaPresets = [2, 3, 4, 6, 8, 9, 12];

  /// Coeficiente binomial exato C(n, k). Retorna 0 quando k < 0 ou k > n.
  int binomial(int n, int k) {
    if (k < 0 || k > n || n < 0) return 0;
    if (k == 0 || k == n) return 1;

    final effectiveK = k > n - k ? n - k : k;
    var result = 1;
    for (var i = 1; i <= effectiveK; i++) {
      result = (result * (n - effectiveK + i)) ~/ i;
    }
    return result;
  }

  /// Quantidade de apostas simples de 6 dezenas contidas em um jogo de [numberCount] dezenas.
  int simpleCombinationsCount(int numberCount) {
    _validateBetSize(numberCount);
    return binomial(numberCount, minNumbers);
  }

  /// Custo teórico de um jogo individual de [numberCount] dezenas.
  double calculateGameCost(
    int numberCount, {
    double simpleBetPrice = defaultSimpleBetPrice,
  }) {
    if (simpleBetPrice < 0) {
      throw ArgumentError.value(
        simpleBetPrice,
        'simpleBetPrice',
        'O preço base da aposta simples não pode ser negativo.',
      );
    }
    return simpleCombinationsCount(numberCount) * simpleBetPrice;
  }

  /// Custo teórico total de um bilhete considerando múltiplos jogos e concursos (Teimosinha).
  double calculateTicketTheoreticalCost({
    required List<int> gameNumberCounts,
    int contestCount = 1,
    double simpleBetPrice = defaultSimpleBetPrice,
  }) {
    if (contestCount < 1) {
      throw ArgumentError.value(
        contestCount,
        'contestCount',
        'A quantidade de concursos deve ser maior ou igual a 1.',
      );
    }
    final perContestCost = gameNumberCounts.fold<double>(
      0.0,
      (sum, count) =>
          sum + calculateGameCost(count, simpleBetPrice: simpleBetPrice),
    );
    return perContestCost * contestCount;
  }

  /// Calcula exatamente quantas Senas, Quinas e Quadras um jogo de [betSize] dezenas
  /// com [hitCount] acertos recebe em [draw].
  PrizeBreakdown calculateGamePrize({
    required int betSize,
    required int hitCount,
    required DrawResult draw,
  }) {
    _validateBetSize(betSize);
    if (hitCount < 0 || hitCount > minNumbers || hitCount > betSize) {
      throw ArgumentError.value(
        hitCount,
        'hitCount',
        'A quantidade de acertos ($hitCount) é inválida para um jogo de $betSize dezenas.',
      );
    }

    final misses = betSize - hitCount;
    final senaCount = binomial(hitCount, 6) * binomial(misses, 0);
    final quinaCount = binomial(hitCount, 5) * binomial(misses, 1);
    final quadraCount = binomial(hitCount, 4) * binomial(misses, 2);

    final senaAccumulatedWarning =
        senaCount > 0 &&
        (draw.accumulated == true ||
            (draw.senaPrize == 0 && (draw.senaWinners ?? 0) == 0));

    final double? grossPrize;
    if (!draw.hasPrizeBreakdown) {
      grossPrize = null;
    } else {
      grossPrize =
          senaCount * (draw.senaPrize ?? 0.0) +
          quinaCount * (draw.quinaPrize ?? 0.0) +
          quadraCount * (draw.quadraPrize ?? 0.0);
    }

    return PrizeBreakdown(
      senaCount: senaCount,
      quinaCount: quinaCount,
      quadraCount: quadraCount,
      grossPrize: grossPrize,
      senaAccumulatedWarning: senaAccumulatedWarning,
    );
  }

  void _validateBetSize(int numberCount) {
    if (numberCount < minNumbers || numberCount > maxNumbers) {
      throw ArgumentError.value(
        numberCount,
        'numberCount',
        'O jogo deve ter entre $minNumbers e $maxNumbers dezenas.',
      );
    }
  }
}
