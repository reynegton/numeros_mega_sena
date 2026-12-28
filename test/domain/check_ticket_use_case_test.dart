import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/check_ticket_use_case.dart';

void main() {
  const useCase = CheckTicketUseCase();
  final now = DateTime(2026, 12, 28);

  group('CheckTicketUseCase', () {
    test('confere bilhete avulso e normaliza dezenas fora de ordem', () {
      final ticket = Ticket(
        id: 't1',
        title: 'Avulso',
        startContest: 3099,
        games: [
          TicketGame(id: 'g1', numbers: [57, 43, 30, 10, 28, 33]),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );
      final draw = DrawResult(
        contestNumber: 3099,
        numbers: [51, 33, 28, 57, 43, 30],
        source: DrawSource.api,
        senaPrize: 15000000.0,
        quinaPrize: 50000.0,
        quadraPrize: 800.0,
      );

      final result = useCase.checkTicketAgainstDraw(ticket: ticket, draw: draw);
      expect(ticket.isTeimosinha, isFalse);
      expect(ticket.endContest, 3099);
      expect(ticket.coversContest(3099), isTrue);
      expect(ticket.coversContest(3100), isFalse);
      expect(result.totalQuinas, 1);
      expect(result.grossPrize, 50000.0);
      expect(result.mySharePrize, 50000.0);
      expect(result.isPendingOfficialRateio, isFalse);
    });

    test('Teimosinha cobre faixa exata de concursos start..end', () {
      final teimosinha = Ticket(
        id: 't2',
        title: 'Teimosinha 4x',
        startContest: 3100,
        contestCount: 4,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 24.0,
        createdAt: now,
      );

      expect(teimosinha.isTeimosinha, isTrue);
      expect(teimosinha.endContest, 3103);
      expect(teimosinha.coveredContests, [3100, 3101, 3102, 3103]);
      expect(teimosinha.coversContest(3099), isFalse);
      expect(teimosinha.coversContest(3100), isTrue);
      expect(teimosinha.coversContest(3103), isTrue);
      expect(teimosinha.coversContest(3104), isFalse);
    });

    test('Bolão divide prêmio bruto proporcionalmente entre vários jogos e cotas', () {
      final bolao = Ticket(
        id: 'b1',
        title: 'Bolão Amigos',
        startContest: 3100,
        isBolao: true,
        totalShares: 10,
        myShares: 2,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6]), // Quina (5 acertos)
          TicketGame(id: 'g2', numbers: [1, 2, 3, 4, 10, 11]), // Quadra (4 acertos)
        ],
        amountPaid: 30.0,
        createdAt: now,
      );
      final draw = DrawResult(
        contestNumber: 3100,
        numbers: [1, 2, 3, 4, 5, 50],
        source: DrawSource.api,
        senaPrize: 20000000.0,
        quinaPrize: 40000.0,
        quadraPrize: 1000.0,
      );

      final result = useCase.checkTicketAgainstDraw(ticket: bolao, draw: draw);
      expect(bolao.shareRatio, closeTo(0.2, 1e-9));
      expect(result.totalQuinas, 1);
      expect(result.totalQuadras, 1);
      expect(result.grossPrize, 41000.0);
      expect(result.mySharePrize, closeTo(8200.0, 1e-9));
    });

    test('Modo Ansiedade simula contra bilhetes e favoritos sem rateio', () {
      final ticket = Ticket(
        id: 't3',
        startContest: 3100,
        games: [
          TicketGame(id: 'g1', numbers: [4, 12, 23, 35, 48, 59]),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );
      final favorite = FavoriteGame(
        id: 'f1',
        name: 'Fixos da família',
        numbers: [4, 12, 23, 35, 48, 60],
        createdAt: now,
      );

      final ticketResults = useCase.simulateDrawAgainstTickets(
        drawnNumbers: [4, 12, 23, 35, 48, 59],
        tickets: [ticket],
      );
      expect(ticketResults.single.drawResult.isSimulation, isTrue);
      expect(ticketResults.single.totalSenas, 1);
      expect(ticketResults.single.grossPrize, isNull);
      expect(ticketResults.single.mySharePrize, isNull);
      expect(ticketResults.single.isPendingOfficialRateio, isTrue);

      final favoriteResults = useCase.simulateDrawAgainstFavorites(
        drawnNumbers: [4, 12, 23, 35, 48, 59],
        favorites: [favorite],
      );
      expect(favoriteResults.single.hitCount, 5);
      expect(favoriteResults.single.prizeBreakdown.quinaCount, 1);
      expect(favoriteResults.single.prizeBreakdown.grossPrize, isNull);
    });
  });

  group('DrawResult.compareWith', () {
    test('detecta divergências entre manual provisório e oficial da API', () {
      final manual = DrawResult.manualProvisional(
        contestNumber: 3100,
        numbers: [4, 12, 23, 35, 48, 58],
      );
      final official = DrawResult(
        contestNumber: 3100,
        numbers: [4, 12, 23, 35, 48, 59],
        source: DrawSource.api,
      );

      final diff = manual.compareWith(official);
      expect(diff.hasDivergence, isTrue);
      expect(diff.matchingNumbers, [4, 12, 23, 35, 48]);
      expect(diff.onlyInManual, [58]);
      expect(diff.onlyInOfficial, [59]);
    });

    test('confirma quando manual provisório bate exatamente com o oficial', () {
      final manual = DrawResult.manualProvisional(
        contestNumber: 3100,
        numbers: [59, 48, 35, 23, 12, 4],
      );
      final official = DrawResult(
        contestNumber: 3100,
        numbers: [4, 12, 23, 35, 48, 59],
        source: DrawSource.api,
      );

      final diff = manual.compareWith(official);
      expect(diff.hasDivergence, isFalse);
      expect(diff.matchingNumbers, [4, 12, 23, 35, 48, 59]);
      expect(diff.onlyInManual, isEmpty);
      expect(diff.onlyInOfficial, isEmpty);
    });
  });

  group('FavoriteGame.toTicket', () {
    test('converte favorito em bilhete real preservando dezenas e notas', () {
      final favorite = FavoriteGame(
        id: 'fav1',
        name: 'Aniversários',
        numbers: [30, 5, 12, 22, 44, 1],
        createdAt: now,
        notes: 'Usado todo sábado',
      );

      final ticket = favorite.toTicket(
        ticketId: 'tk1',
        gameId: 'gm1',
        startContest: 3101,
        contestCount: 2,
        amountPaid: 12.0,
        createdAt: now,
      );

      expect(ticket.id, 'tk1');
      expect(ticket.title, 'Aniversários');
      expect(ticket.startContest, 3101);
      expect(ticket.contestCount, 2);
      expect(ticket.amountPaid, 12.0);
      expect(ticket.notes, 'Usado todo sábado');
      expect(ticket.games.single.id, 'gm1');
      expect(ticket.games.single.numbers, [1, 5, 12, 22, 30, 44]);
      expect(ticket.games.single.label, 'Aniversários');
    });
  });
}
