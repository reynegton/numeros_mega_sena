/// Um jogo individual pertencente a um bilhete (6 a 20 dezenas únicas entre 1 e 60).
class TicketGame {
  TicketGame({
    required this.id,
    required List<int> numbers,
    this.label,
  }) : numbers = normalizeNumbers(numbers);

  final String id;

  /// Dezenas ordenadas, únicas e imutáveis (6 a 20 dezenas em 1..60).
  final List<int> numbers;

  final String? label;

  /// Valida, ordena e torna imutável uma lista de dezenas de aposta (6..20, 1..60).
  static List<int> normalizeNumbers(List<int> rawNumbers) {
    if (rawNumbers.length < 6 || rawNumbers.length > 20) {
      throw ArgumentError.value(
        rawNumbers,
        'numbers',
        'A aposta deve ter entre 6 e 20 dezenas.',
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
          'As dezenas da aposta não podem se repetir.',
        );
      }
    }

    final sorted = seen.toList()..sort();
    return List.unmodifiable(sorted);
  }
}

/// Representa um bilhete apostado: avulso, Teimosinha e/ou Bolão.
class Ticket {
  Ticket({
    required this.id,
    this.title,
    required this.startContest,
    this.contestCount = 1,
    required List<TicketGame> games,
    this.isBolao = false,
    this.totalShares = 1,
    this.myShares = 1,
    required this.amountPaid,
    required this.createdAt,
    this.notes,
  }) : games = List.unmodifiable(games) {
    if (startContest < 1) {
      throw ArgumentError.value(
        startContest,
        'startContest',
        'O concurso inicial deve ser maior ou igual a 1.',
      );
    }
    if (contestCount < 1) {
      throw ArgumentError.value(
        contestCount,
        'contestCount',
        'A quantidade de concursos deve ser maior ou igual a 1.',
      );
    }
    if (this.games.isEmpty) {
      throw ArgumentError.value(
        games,
        'games',
        'O bilhete deve conter ao menos um jogo.',
      );
    }
    if (totalShares < 1) {
      throw ArgumentError.value(
        totalShares,
        'totalShares',
        'O total de cotas deve ser maior ou igual a 1.',
      );
    }
    if (myShares < 1 || myShares > totalShares) {
      throw ArgumentError.value(
        myShares,
        'myShares',
        'Suas cotas devem estar entre 1 e o total de cotas ($totalShares).',
      );
    }
    if (amountPaid < 0) {
      throw ArgumentError.value(
        amountPaid,
        'amountPaid',
        'O valor pago não pode ser negativo.',
      );
    }
  }

  final String id;
  final String? title;
  final int startContest;
  final int contestCount;
  final List<TicketGame> games;
  final bool isBolao;
  final int totalShares;
  final int myShares;
  final double amountPaid;
  final DateTime createdAt;
  final String? notes;

  int get endContest => startContest + contestCount - 1;

  bool get isTeimosinha => contestCount > 1;

  double get shareRatio => isBolao ? myShares / totalShares : 1.0;

  bool coversContest(int contest) =>
      contest >= startContest && contest <= endContest;

  List<int> get coveredContests => List.unmodifiable(
    List.generate(contestCount, (index) => startContest + index),
  );
}
