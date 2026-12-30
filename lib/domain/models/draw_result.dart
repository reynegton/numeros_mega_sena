import 'lottery_game_type.dart';

/// Origem do resultado de um concurso de loteria.
enum DrawSource {
  /// Obtido automaticamente de uma API pública (oficial Caixa ou fallback).
  api,

  /// Cadastrado manualmente pelo usuário (ex.: conferência provisória).
  manual,
}

/// Resultado de rateio de uma faixa de premiação de um sorteio.
class PrizeTierResult {
  const PrizeTierResult({
    required this.tier,
    required this.hitCount,
    required this.label,
    this.winners,
    this.prize,
  });

  final int tier;
  final int hitCount;
  final String label;
  final int? winners;
  final double? prize;
}

/// Diferença entre um resultado manual provisório e o resultado oficial da API.
class DrawComparisonDiff {
  DrawComparisonDiff({
    required List<int> matchingNumbers,
    required List<int> onlyInManual,
    required List<int> onlyInOfficial,
  }) : matchingNumbers = List.unmodifiable(matchingNumbers),
       onlyInManual = List.unmodifiable(onlyInManual),
       onlyInOfficial = List.unmodifiable(onlyInOfficial);

  final List<int> matchingNumbers;
  final List<int> onlyInManual;
  final List<int> onlyInOfficial;

  bool get hasDivergence =>
      onlyInManual.isNotEmpty || onlyInOfficial.isNotEmpty;
}

/// Representa o resultado de um concurso de loteria (oficial, manual ou simulação).
class DrawResult {
  DrawResult({
    required this.contestNumber,
    required List<int> numbers,
    required this.source,
    this.gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
    this.isSimulation = false,
    this.drawDate,
    List<int>? drawOrder,
    this.accumulated,
    this.senaPrize,
    this.quinaPrize,
    this.quadraPrize,
    this.senaWinners,
    this.quinaWinners,
    this.quadraWinners,
    List<PrizeTierResult>? prizeTiers,
    List<PrizeTierResult>? secondaryPrizeTiers,
    this.nextContestNumber,
    this.nextDrawDate,
    this.estimatedNextPrize,
    this.accumulatedNextPrize,
  }) : numbers = _normalizeDrawNumbers(numbers, spec: gameType.spec),
       secondaryNumbers = secondaryNumbers == null
           ? null
           : _normalizeDrawNumbers(
               secondaryNumbers,
               spec: gameType.spec,
               paramName: 'secondaryNumbers',
             ),
       drawOrder = drawOrder == null
           ? null
           : List.unmodifiable(
               _validateOrderNumbers(drawOrder, spec: gameType.spec),
             ),
       prizeTiers = prizeTiers == null ? null : List.unmodifiable(prizeTiers),
       secondaryPrizeTiers = secondaryPrizeTiers == null
           ? null
           : List.unmodifiable(secondaryPrizeTiers) {
    if (!isSimulation && contestNumber < 1) {
      throw ArgumentError.value(
        contestNumber,
        'contestNumber',
        'O número do concurso deve ser maior ou igual a 1.',
      );
    }
  }

  /// Cria uma simulação temporária ("Modo Ansiedade") que não deve ser persistida.
  factory DrawResult.simulation({
    required List<int> numbers,
    int contestNumber = 0,
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
    List<PrizeTierResult>? prizeTiers,
    List<PrizeTierResult>? secondaryPrizeTiers,
  }) {
    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.manual,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
      prizeTiers: prizeTiers,
      secondaryPrizeTiers: secondaryPrizeTiers,
      isSimulation: true,
    );
  }

  /// Cria um resultado manual provisório (rateio opcional) antes da API atualizar.
  factory DrawResult.manualProvisional({
    required int contestNumber,
    required List<int> numbers,
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
    DateTime? drawDate,
    double? senaPrize,
    double? quinaPrize,
    double? quadraPrize,
    List<PrizeTierResult>? prizeTiers,
    List<PrizeTierResult>? secondaryPrizeTiers,
  }) {
    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.manual,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
      drawDate: drawDate,
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
      prizeTiers: prizeTiers,
      secondaryPrizeTiers: secondaryPrizeTiers,
    );
  }

  final int contestNumber;

  final LotteryGameType gameType;

  /// As dezenas sorteadas do 1º sorteio, ordenadas e imutáveis conforme [gameType].
  final List<int> numbers;

  /// As dezenas do 2º sorteio (ex.: Dupla Sena), quando aplicável.
  final List<int>? secondaryNumbers;

  final DrawSource source;
  final bool isSimulation;
  final DateTime? drawDate;
  final List<int>? drawOrder;
  final bool? accumulated;
  final double? senaPrize;
  final double? quinaPrize;
  final double? quadraPrize;
  final int? senaWinners;
  final int? quinaWinners;
  final int? quadraWinners;
  final List<PrizeTierResult>? prizeTiers;
  final List<PrizeTierResult>? secondaryPrizeTiers;
  final int? nextContestNumber;
  final DateTime? nextDrawDate;
  final double? estimatedNextPrize;
  final double? accumulatedNextPrize;

  /// Retorna [prizeTiers] se preenchido, ou constrói a partir dos campos legados da Mega-Sena.
  List<PrizeTierResult> get effectivePrizeTiers {
    final explicit = prizeTiers;
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    if (gameType == LotteryGameType.megaSena) {
      final legacy = <PrizeTierResult>[
        if (senaPrize != null || senaWinners != null)
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: senaWinners,
            prize: senaPrize,
          ),
        if (quinaPrize != null || quinaWinners != null)
          PrizeTierResult(
            tier: 2,
            hitCount: 5,
            label: 'Quina',
            winners: quinaWinners,
            prize: quinaPrize,
          ),
        if (quadraPrize != null || quadraWinners != null)
          PrizeTierResult(
            tier: 3,
            hitCount: 4,
            label: 'Quadra',
            winners: quadraWinners,
            prize: quadraPrize,
          ),
      ];
      return List.unmodifiable(legacy);
    }
    return const [];
  }

  /// Indica se ao menos uma faixa de rateio possui valor informado.
  bool get hasPrizeBreakdown =>
      senaPrize != null ||
      quinaPrize != null ||
      quadraPrize != null ||
      (prizeTiers?.any((tier) => tier.prize != null) ?? false) ||
      (secondaryPrizeTiers?.any((tier) => tier.prize != null) ?? false);

  /// Indica se é um resultado salvo manualmente (não é apenas simulação).
  bool get isProvisionalManual => source == DrawSource.manual && !isSimulation;

  /// Compara este resultado (tipicamente manual) com outro (tipicamente oficial).
  DrawComparisonDiff compareWith(DrawResult other) {
    final currentSet = numbers.toSet();
    final otherSet = other.numbers.toSet();

    final matching = currentSet.intersection(otherSet).toList()..sort();
    final onlyInManual = currentSet.difference(otherSet).toList()..sort();
    final onlyInOfficial = otherSet.difference(currentSet).toList()..sort();

    return DrawComparisonDiff(
      matchingNumbers: matching,
      onlyInManual: onlyInManual,
      onlyInOfficial: onlyInOfficial,
    );
  }

  static List<int> _normalizeDrawNumbers(
    List<int> rawNumbers, {
    required LotterySpec spec,
    String paramName = 'numbers',
  }) {
    if (rawNumbers.length != spec.drawnCount) {
      throw ArgumentError.value(
        rawNumbers,
        paramName,
        'O resultado de ${spec.displayName} deve conter exatamente ${spec.drawnCount} dezenas.',
      );
    }

    final seen = <int>{};
    for (final number in rawNumbers) {
      if (!spec.isValidBall(number)) {
        throw ArgumentError.value(
          number,
          paramName,
          'As dezenas de ${spec.displayName} devem estar entre ${spec.minBall} e ${spec.maxBall}.',
        );
      }
      if (!seen.add(number)) {
        throw ArgumentError.value(
          number,
          paramName,
          'As dezenas do resultado não podem se repetir.',
        );
      }
    }

    final sorted = seen.toList()..sort();
    return List.unmodifiable(sorted);
  }

  static List<int> _validateOrderNumbers(
    List<int> rawOrder, {
    required LotterySpec spec,
  }) {
    if (rawOrder.length != spec.drawnCount) {
      throw ArgumentError.value(
        rawOrder,
        'drawOrder',
        'A ordem de sorteio de ${spec.displayName} deve conter exatamente ${spec.drawnCount} dezenas.',
      );
    }
    final seen = <int>{};
    for (final number in rawOrder) {
      if (!spec.isValidBall(number)) {
        throw ArgumentError.value(
          number,
          'drawOrder',
          'As dezenas da ordem de sorteio de ${spec.displayName} devem estar entre ${spec.minBall} e ${spec.maxBall}.',
        );
      }
      if (!seen.add(number)) {
        throw ArgumentError.value(
          number,
          'drawOrder',
          'A ordem de sorteio não pode conter dezenas repetidas.',
        );
      }
    }
    return List<int>.from(rawOrder);
  }
}
