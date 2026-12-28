import '../models/check_result.dart';
import '../models/draw_result.dart';
import '../models/favorite_game.dart';
import '../models/ticket.dart';
import 'prize_calculator.dart';

/// Confere bilhetes e favoritos contra sorteios reais, manuais ou simulações.
class CheckTicketUseCase {
  const CheckTicketUseCase({
    this.prizeCalculator = const PrizeCalculator(),
  });

  final PrizeCalculator prizeCalculator;

  /// Confere um único [game] contra [draw].
  GameCheckResult checkGame({
    required TicketGame game,
    required DrawResult draw,
  }) {
    final drawSet = draw.numbers.toSet();
    final matched = game.numbers.where(drawSet.contains).toList()..sort();

    final prizeBreakdown = prizeCalculator.calculateGamePrize(
      betSize: game.numbers.length,
      hitCount: matched.length,
      draw: draw,
    );

    return GameCheckResult(
      game: game,
      matchedNumbers: matched,
      prizeBreakdown: prizeBreakdown,
    );
  }

  /// Confere todos os jogos de um [ticket] contra [draw].
  TicketContestCheckResult checkTicketAgainstDraw({
    required Ticket ticket,
    required DrawResult draw,
  }) {
    final gameResults = ticket.games
        .map((game) => checkGame(game: game, draw: draw))
        .toList(growable: false);

    return TicketContestCheckResult(
      ticket: ticket,
      drawResult: draw,
      gameResults: gameResults,
    );
  }

  /// Simula um sorteio ("Modo Ansiedade") contra todos os bilhetes informados sem persistir.
  List<TicketContestCheckResult> simulateDrawAgainstTickets({
    required List<int> drawnNumbers,
    required List<Ticket> tickets,
  }) {
    final simulation = DrawResult.simulation(numbers: drawnNumbers);
    return tickets
        .map((ticket) => checkTicketAgainstDraw(ticket: ticket, draw: simulation))
        .toList(growable: false);
  }

  /// Simula um sorteio ("Modo Ansiedade") contra todos os jogos favoritos sem persistir.
  List<GameCheckResult> simulateDrawAgainstFavorites({
    required List<int> drawnNumbers,
    required List<FavoriteGame> favorites,
  }) {
    final simulation = DrawResult.simulation(numbers: drawnNumbers);
    return favorites
        .map(
          (favorite) => checkGame(
            game: TicketGame(
              id: favorite.id,
              numbers: favorite.numbers,
              label: favorite.name,
            ),
            draw: simulation,
          ),
        )
        .toList(growable: false);
  }
}
