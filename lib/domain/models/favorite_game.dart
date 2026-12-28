import 'ticket.dart';

/// Modelo reutilizável de dezenas favoritas (não entra no financeiro até virar bilhete).
class FavoriteGame {
  FavoriteGame({
    required this.id,
    required this.name,
    required List<int> numbers,
    required this.createdAt,
    this.notes,
  }) : numbers = TicketGame.normalizeNumbers(numbers);

  final String id;
  final String name;
  final List<int> numbers;
  final DateTime createdAt;
  final String? notes;

  /// Converte este favorito em um bilhete real pronto para entrar na conferência e balanço.
  Ticket toTicket({
    required String ticketId,
    required String gameId,
    required int startContest,
    int contestCount = 1,
    required double amountPaid,
    DateTime? createdAt,
    String? title,
  }) {
    return Ticket(
      id: ticketId,
      title: title ?? name,
      startContest: startContest,
      contestCount: contestCount,
      games: [
        TicketGame(
          id: gameId,
          numbers: numbers,
          label: name,
        ),
      ],
      amountPaid: amountPaid,
      createdAt: createdAt ?? DateTime.now(),
      notes: notes,
    );
  }
}
