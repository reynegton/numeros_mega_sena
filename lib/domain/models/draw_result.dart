/// Origem do resultado de um concurso da Mega-Sena.
enum DrawSource {
  /// Obtido automaticamente de uma API pública (oficial Caixa ou fallback).
  api,

  /// Cadastrado manualmente pelo usuário (ex.: conferência provisória).
  manual,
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

/// Representa o resultado de um concurso da Mega-Sena (oficial, manual ou simulação).
class DrawResult {
  DrawResult({
    required this.contestNumber,
    required List<int> numbers,
    required this.source,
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
    this.nextContestNumber,
    this.nextDrawDate,
    this.estimatedNextPrize,
    this.accumulatedNextPrize,
  }) : numbers = _normalizeDrawNumbers(numbers),
       drawOrder = drawOrder == null
           ? null
           : List.unmodifiable(_validateOrderNumbers(drawOrder)) {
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
  }) {
    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.manual,
      isSimulation: true,
    );
  }

  /// Cria um resultado manual provisório (rateio opcional) antes da API atualizar.
  factory DrawResult.manualProvisional({
    required int contestNumber,
    required List<int> numbers,
    DateTime? drawDate,
    double? senaPrize,
    double? quinaPrize,
    double? quadraPrize,
  }) {
    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.manual,
      drawDate: drawDate,
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
    );
  }

  final int contestNumber;

  /// As 6 dezenas sorteadas, ordenadas e imutáveis, no intervalo 1..60.
  final List<int> numbers;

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
  final int? nextContestNumber;
  final DateTime? nextDrawDate;
  final double? estimatedNextPrize;
  final double? accumulatedNextPrize;

  /// Indica se ao menos uma faixa de rateio possui valor informado.
  bool get hasPrizeBreakdown =>
      senaPrize != null || quinaPrize != null || quadraPrize != null;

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

  static List<int> _normalizeDrawNumbers(List<int> rawNumbers) {
    if (rawNumbers.length != 6) {
      throw ArgumentError.value(
        rawNumbers,
        'numbers',
        'O resultado deve conter exatamente 6 dezenas.',
      );
    }

    final seen = <int>{};
    for (final number in rawNumbers) {
      if (number < 1 || number > 60) {
        throw ArgumentError.value(
          number,
          'numbers',
          'As dezenas devem estar entre 1 e 60.',
        );
      }
      if (!seen.add(number)) {
        throw ArgumentError.value(
          number,
          'numbers',
          'As dezenas do resultado não podem se repetir.',
        );
      }
    }

    final sorted = seen.toList()..sort();
    return List.unmodifiable(sorted);
  }

  static List<int> _validateOrderNumbers(List<int> rawOrder) {
    if (rawOrder.length != 6) {
      throw ArgumentError.value(
        rawOrder,
        'drawOrder',
        'A ordem de sorteio deve conter exatamente 6 dezenas.',
      );
    }
    final seen = <int>{};
    for (final number in rawOrder) {
      if (number < 1 || number > 60) {
        throw ArgumentError.value(
          number,
          'drawOrder',
          'As dezenas da ordem de sorteio devem estar entre 1 e 60.',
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
