import '../models/check_result.dart';
import '../models/draw_result.dart';
import '../models/favorite_game.dart';
import '../models/lottery_game_type.dart';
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
    if (game.gameType != draw.gameType) {
      throw ArgumentError(
        'Modalidade incompatível: jogo de ${game.gameType.spec.displayName} não pode ser conferido com sorteio de ${draw.gameType.spec.displayName}.',
      );
    }

    final drawSet = draw.numbers.toSet();
    final matched = game.numbers.where(drawSet.contains).toList()..sort();

    final prizeBreakdown = prizeCalculator.calculateGamePrize(
      betSize: game.numbers.length,
      hitCount: matched.length,
      draw: draw,
    );

    List<int> secondaryMatched = const [];
    PrizeBreakdown? secondaryPrizeBreakdown;
    final secondaryNumbers = draw.secondaryNumbers;
    if (secondaryNumbers != null && draw.gameType.spec.hasSecondaryDraw) {
      final secondarySet = secondaryNumbers.toSet();
      secondaryMatched = game.numbers.where(secondarySet.contains).toList()
        ..sort();
      secondaryPrizeBreakdown = prizeCalculator.calculateGamePrize(
        betSize: game.numbers.length,
        hitCount: secondaryMatched.length,
        draw: draw,
        useSecondaryDraw: true,
      );
    }

    return GameCheckResult(
      game: game,
      matchedNumbers: matched,
      prizeBreakdown: prizeBreakdown,
      secondaryMatchedNumbers: secondaryMatched,
      secondaryPrizeBreakdown: secondaryPrizeBreakdown,
    );
  }

  /// Confere todos os jogos de um [ticket] contra [draw].
  TicketContestCheckResult checkTicketAgainstDraw({
    required Ticket ticket,
    required DrawResult draw,
  }) {
    if (ticket.gameType != draw.gameType) {
      throw ArgumentError(
        'Modalidade incompatível: bilhete de ${ticket.gameType.spec.displayName} não pode ser conferido com sorteio de ${draw.gameType.spec.displayName}.',
      );
    }

    final gameResults = ticket.games
        .map((game) => checkGame(game: game, draw: draw))
        .toList(growable: false);

    return TicketContestCheckResult(
      ticket: ticket,
      drawResult: draw,
      gameResults: gameResults,
    );
  }

  /// Simula um sorteio ("Modo Ansiedade") contra todos os bilhetes da modalidade informada sem persistir.
  List<TicketContestCheckResult> simulateDrawAgainstTickets({
    required List<int> drawnNumbers,
    required List<Ticket> tickets,
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
  }) {
    final simulation = DrawResult.simulation(
      numbers: drawnNumbers,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
    );
    return tickets
        .where((ticket) => ticket.gameType == gameType)
        .map((ticket) => checkTicketAgainstDraw(ticket: ticket, draw: simulation))
        .toList(growable: false);
  }

  /// Simula um sorteio ("Modo Ansiedade") contra todos os jogos favoritos da modalidade informada sem persistir.
  List<GameCheckResult> simulateDrawAgainstFavorites({
    required List<int> drawnNumbers,
    required List<FavoriteGame> favorites,
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
  }) {
    final simulation = DrawResult.simulation(
      numbers: drawnNumbers,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
    );
    return favorites
        .where((favorite) => favorite.gameType == gameType)
        .map(
          (favorite) => checkGame(
            game: TicketGame(
              id: favorite.id,
              numbers: favorite.numbers,
              label: favorite.name,
              gameType: favorite.gameType,
            ),
            draw: simulation,
          ),
        )
        .toList(growable: false);
  }
}
