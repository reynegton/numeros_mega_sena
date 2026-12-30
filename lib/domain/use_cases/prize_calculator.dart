import '../models/check_result.dart';
import '../models/draw_result.dart';
import '../models/lottery_game_type.dart';

/// Regras matemáticas oficiais de custo e premiação combinatória das modalidades.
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

  /// Quantidade de apostas simples contidas em um jogo de [numberCount] dezenas.
  int simpleCombinationsCount(
    int numberCount, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    _validateBetSize(numberCount, gameType: gameType);
    return binomial(numberCount, gameType.spec.minBetNumbers);
  }

  /// Custo teórico de um jogo individual de [numberCount] dezenas.
  double calculateGameCost(
    int numberCount, {
    double? simpleBetPrice,
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final effectivePrice =
        simpleBetPrice ?? gameType.spec.defaultSimpleBetPrice;
    if (effectivePrice < 0) {
      throw ArgumentError.value(
        effectivePrice,
        'simpleBetPrice',
        'O preço base da aposta simples não pode ser negativo.',
      );
    }
    return simpleCombinationsCount(numberCount, gameType: gameType) *
        effectivePrice;
  }

  /// Custo teórico total de um bilhete considerando múltiplos jogos e concursos (Teimosinha).
  double calculateTicketTheoreticalCost({
    required List<int> gameNumberCounts,
    int contestCount = 1,
    double? simpleBetPrice,
    LotteryGameType gameType = LotteryGameType.megaSena,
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
          sum +
          calculateGameCost(
            count,
            simpleBetPrice: simpleBetPrice,
            gameType: gameType,
          ),
    );
    return perContestCost * contestCount;
  }

  /// Calcula exatamente a premiação combinatória de um jogo de [betSize] dezenas
  /// com [hitCount] acertos em [draw].
  PrizeBreakdown calculateGamePrize({
    required int betSize,
    required int hitCount,
    required DrawResult draw,
    bool useSecondaryDraw = false,
  }) {
    final gameType = draw.gameType;
    final spec = gameType.spec;
    _validateBetSize(betSize, gameType: gameType);
    if (hitCount < 0 || hitCount > spec.drawnCount || hitCount > betSize) {
      throw ArgumentError.value(
        hitCount,
        'hitCount',
        'A quantidade de acertos ($hitCount) é inválida para um jogo de $betSize dezenas.',
      );
    }

    final misses = betSize - hitCount;
    final countsByHit = <int, int>{};

    for (final tier in spec.prizeTiers) {
      final int count;
      if (spec.minBetNumbers != spec.drawnCount || tier.hitCount == 0) {
        // Na Lotomania (50 escolhidas, 20 sorteadas) ou na faixa de 0 acertos,
        // não há desdobramento combinatório em apostas simples de tamanho `drawnCount`.
        count = hitCount == tier.hitCount ? 1 : 0;
      } else {
        final nonDrawn = spec.drawnCount - tier.hitCount;
        count = binomial(hitCount, tier.hitCount) * binomial(misses, nonDrawn);
      }
      if (count > 0) {
        countsByHit[tier.hitCount] = count;
      }
    }

    final tiers = useSecondaryDraw
        ? (draw.secondaryPrizeTiers ?? const <PrizeTierResult>[])
        : draw.effectivePrizeTiers;
    final tierByHit = {for (final tier in tiers) tier.hitCount: tier};
    final hasTiersWithPrize = tiers.any((tier) => tier.prize != null);

    final double? grossPrize;
    if (!hasTiersWithPrize) {
      grossPrize = null;
    } else {
      var total = 0.0;
      for (final entry in countsByHit.entries) {
        total += entry.value * (tierByHit[entry.key]?.prize ?? 0.0);
      }
      grossPrize = total;
    }

    final isSenaGame =
        gameType == LotteryGameType.megaSena ||
        gameType == LotteryGameType.duplaSena;
    final senaCount = isSenaGame ? (countsByHit[6] ?? 0) : 0;
    final quinaCount = isSenaGame ? (countsByHit[5] ?? 0) : 0;
    final quadraCount = isSenaGame ? (countsByHit[4] ?? 0) : 0;

    PrizeTierSpec? mainTierSpec;
    for (final tier in spec.prizeTiers) {
      if (tier.canAccumulate) {
        mainTierSpec = tier;
        break;
      }
    }

    var senaAccumulatedWarning = false;
    if (mainTierSpec != null) {
      final mainCount = countsByHit[mainTierSpec.hitCount] ?? 0;
      final mainTierResult = tierByHit[mainTierSpec.hitCount];
      final mainPrize = mainTierResult?.prize;
      final mainWinners = mainTierResult?.winners;
      senaAccumulatedWarning =
          mainCount > 0 &&
          ((!useSecondaryDraw && draw.accumulated == true) ||
              (mainPrize == 0 && (mainWinners ?? 0) == 0));
    }

    return PrizeBreakdown(
      senaCount: senaCount,
      quinaCount: quinaCount,
      quadraCount: quadraCount,
      countsByHit: Map.unmodifiable(countsByHit),
      grossPrize: grossPrize,
      senaAccumulatedWarning: senaAccumulatedWarning,
    );
  }

  void _validateBetSize(
    int numberCount, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final spec = gameType.spec;
    if (!spec.isValidBetSize(numberCount)) {
      final rangeText = spec.minBetNumbers == spec.maxBetNumbers
          ? 'exatamente ${spec.minBetNumbers}'
          : 'entre ${spec.minBetNumbers} e ${spec.maxBetNumbers}';
      throw ArgumentError.value(
        numberCount,
        'numberCount',
        'O jogo de ${spec.displayName} deve ter $rangeText dezenas.',
      );
    }
  }
}
