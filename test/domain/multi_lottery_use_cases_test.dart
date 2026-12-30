import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/bulk_game_parser.dart';
import 'package:mega_sena_conferencia/domain/use_cases/check_ticket_use_case.dart';
import 'package:mega_sena_conferencia/domain/use_cases/financial_summary_use_case.dart';
import 'package:mega_sena_conferencia/domain/use_cases/historical_check_use_case.dart';
import 'package:mega_sena_conferencia/domain/use_cases/prize_calculator.dart';

void main() {
  const prizeCalculator = PrizeCalculator();
  const checkTicketUseCase = CheckTicketUseCase(prizeCalculator: prizeCalculator);
  const historicalCheckUseCase = HistoricalCheckUseCase(
    prizeCalculator: prizeCalculator,
  );
  const bulkGameParser = BulkGameParser();
  const financialSummaryUseCase = FinancialSummaryUseCase(
    checkTicketUseCase: checkTicketUseCase,
  );
  final now = DateTime(2026, 12, 30);

  group('PrizeCalculator multi-loteria', () {
    test('calcula custos e combinações oficiais por modalidade', () {
      expect(
        prizeCalculator.simpleCombinationsCount(
          16,
          gameType: LotteryGameType.lotofacil,
        ),
        16,
      );
      expect(
        prizeCalculator.calculateGameCost(
          15,
          gameType: LotteryGameType.lotofacil,
        ),
        3.5,
      );
      expect(
        prizeCalculator.calculateGameCost(
          16,
          gameType: LotteryGameType.lotofacil,
        ),
        56.0,
      );

      expect(
        prizeCalculator.simpleCombinationsCount(
          6,
          gameType: LotteryGameType.quina,
        ),
        6,
      );
      expect(
        prizeCalculator.calculateGameCost(5, gameType: LotteryGameType.quina),
        3.0,
      );
      expect(
        prizeCalculator.calculateGameCost(6, gameType: LotteryGameType.quina),
        18.0,
      );

      expect(
        prizeCalculator.simpleCombinationsCount(
          50,
          gameType: LotteryGameType.lotomania,
        ),
        1,
      );
      expect(
        prizeCalculator.calculateGameCost(
          50,
          gameType: LotteryGameType.lotomania,
        ),
        3.0,
      );

      expect(
        prizeCalculator.calculateGameCost(
          7,
          gameType: LotteryGameType.duplaSena,
        ),
        21.0,
      );

      expect(
        prizeCalculator.calculateTicketTheoreticalCost(
          gameNumberCounts: [15, 16],
          contestCount: 3,
          gameType: LotteryGameType.lotofacil,
        ),
        (3.5 + 56.0) * 3,
      );

      expect(
        () => prizeCalculator.calculateGameCost(
          49,
          gameType: LotteryGameType.lotomania,
        ),
        throwsArgumentError,
      );
    });

    test('Lotofácil: 16 dezenas com 15 acertos gera 1x15 + 15x14', () {
      final draw = DrawResult(
        contestNumber: 3300,
        gameType: LotteryGameType.lotofacil,
        numbers: List.generate(15, (i) => i + 1),
        source: DrawSource.api,
        accumulated: false,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 15,
            label: '15 acertos',
            winners: 2,
            prize: 1000000.0,
          ),
          PrizeTierResult(
            tier: 2,
            hitCount: 14,
            label: '14 acertos',
            winners: 300,
            prize: 1500.0,
          ),
          PrizeTierResult(
            tier: 3,
            hitCount: 13,
            label: '13 acertos',
            winners: 10000,
            prize: 30.0,
          ),
        ],
      );

      final breakdown = prizeCalculator.calculateGamePrize(
        betSize: 16,
        hitCount: 15,
        draw: draw,
      );

      expect(breakdown.countsByHit, {15: 1, 14: 15});
      expect(breakdown.senaCount, 0);
      expect(breakdown.quinaCount, 0);
      expect(breakdown.quadraCount, 0);
      expect(breakdown.grossPrize, 1000000.0 + 15 * 1500.0);
      expect(breakdown.isWinner, isTrue);
      expect(breakdown.senaAccumulatedWarning, isFalse);
    });

    test('Quina: 6 dezenas com 5 acertos gera 1x5 + 5x4 e zera campos sena/quina/quadra legados', () {
      final draw = DrawResult(
        contestNumber: 6600,
        gameType: LotteryGameType.quina,
        numbers: [10, 20, 30, 40, 80],
        source: DrawSource.api,
        accumulated: false,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 5,
            label: 'Quina',
            winners: 1,
            prize: 5000000.0,
          ),
          PrizeTierResult(
            tier: 2,
            hitCount: 4,
            label: 'Quadra',
            winners: 50,
            prize: 8000.0,
          ),
          PrizeTierResult(
            tier: 3,
            hitCount: 3,
            label: 'Terno',
            winners: 3000,
            prize: 150.0,
          ),
          PrizeTierResult(
            tier: 4,
            hitCount: 2,
            label: 'Duque',
            winners: 80000,
            prize: 4.5,
          ),
        ],
      );

      final breakdown = prizeCalculator.calculateGamePrize(
        betSize: 6,
        hitCount: 5,
        draw: draw,
      );

      expect(breakdown.countsByHit, {5: 1, 4: 5});
      expect(breakdown.senaCount, 0);
      expect(breakdown.quinaCount, 0);
      expect(breakdown.quadraCount, 0);
      expect(breakdown.grossPrize, 5000000.0 + 5 * 8000.0);
      expect(breakdown.isWinner, isTrue);
    });

    test('Lotomania: 0 acertos gera 1 prêmio de 0 acertos; 17 acertos gera 1 prêmio de 17 acertos e zero de 0 acertos', () {
      final draw = DrawResult(
        contestNumber: 2700,
        gameType: LotteryGameType.lotomania,
        numbers: List.generate(20, (i) => i * 5), // 0, 5, ..., 95
        source: DrawSource.api,
        accumulated: true,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 20,
            label: '20 acertos',
            winners: 0,
            prize: 0.0,
          ),
          PrizeTierResult(
            tier: 4,
            hitCount: 17,
            label: '17 acertos',
            winners: 45,
            prize: 3200.0,
          ),
          PrizeTierResult(
            tier: 7,
            hitCount: 0,
            label: '0 acertos',
            winners: 2,
            prize: 110000.0,
          ),
        ],
      );

      final zeroHits = prizeCalculator.calculateGamePrize(
        betSize: 50,
        hitCount: 0,
        draw: draw,
      );
      expect(zeroHits.countsByHit, {0: 1});
      expect(zeroHits.countsByHit[0], 1);
      expect(zeroHits.grossPrize, 110000.0);
      expect(zeroHits.isWinner, isTrue);
      expect(zeroHits.senaAccumulatedWarning, isFalse);

      final seventeenHits = prizeCalculator.calculateGamePrize(
        betSize: 50,
        hitCount: 17,
        draw: draw,
      );
      expect(seventeenHits.countsByHit, {17: 1});
      expect(seventeenHits.countsByHit[17], 1);
      expect(seventeenHits.countsByHit[0] ?? 0, 0);
      expect(seventeenHits.grossPrize, 3200.0);
      expect(seventeenHits.isWinner, isTrue);

      final nonWinning = prizeCalculator.calculateGamePrize(
        betSize: 50,
        hitCount: 14,
        draw: draw,
      );
      expect(nonWinning.countsByHit, isEmpty);
      expect(nonWinning.isWinner, isFalse);
      expect(nonWinning.grossPrize, 0.0);
    });

    test('Dupla Sena: calcula 1º e 2º sorteios e isola warning de acumulação', () {
      final draw = DrawResult(
        contestNumber: 2800,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [10, 11, 12, 13, 14, 15],
        source: DrawSource.api,
        accumulated: true,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 0,
            prize: 0.0,
          ),
          PrizeTierResult(
            tier: 3,
            hitCount: 4,
            label: 'Quadra',
            winners: 100,
            prize: 120.0,
          ),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 1,
            prize: 250000.0,
          ),
          PrizeTierResult(
            tier: 4,
            hitCount: 3,
            label: 'Terno',
            winners: 1000,
            prize: 3.0,
          ),
        ],
      );

      final firstDrawSena = prizeCalculator.calculateGamePrize(
        betSize: 6,
        hitCount: 6,
        draw: draw,
      );
      expect(firstDrawSena.senaCount, 1);
      expect(firstDrawSena.countsByHit, {6: 1});
      expect(firstDrawSena.senaAccumulatedWarning, isTrue);

      final secondDrawSena = prizeCalculator.calculateGamePrize(
        betSize: 6,
        hitCount: 6,
        draw: draw,
        useSecondaryDraw: true,
      );
      expect(secondDrawSena.senaCount, 1);
      expect(secondDrawSena.countsByHit, {6: 1});
      expect(secondDrawSena.grossPrize, 250000.0);
      expect(secondDrawSena.senaAccumulatedWarning, isFalse);
    });
  });

  group('CheckTicketUseCase multi-loteria', () {
    test('Dupla Sena confere 1º e 2º sorteios e consolida no bilhete', () {
      final ticket = Ticket(
        id: 'ds-t1',
        gameType: LotteryGameType.duplaSena,
        startContest: 2805,
        games: [
          TicketGame(
            id: 'ds-g1',
            gameType: LotteryGameType.duplaSena,
            numbers: [1, 2, 3, 4, 5, 6, 7],
          ),
        ],
        amountPaid: 21.0,
        createdAt: now,
      );

      final draw = DrawResult(
        contestNumber: 2805,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 30, 40], // 4 acertos no 1º sorteio (3 Quadras + 4 Ternos)
        secondaryNumbers: [1, 2, 3, 4, 5, 6], // 6 acertos no 2º sorteio (1 Sena + 6 Quinas)
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(tier: 3, hitCount: 4, label: 'Quadra', prize: 100.0),
          PrizeTierResult(tier: 4, hitCount: 3, label: 'Terno', prize: 5.0),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 300000.0),
          PrizeTierResult(tier: 2, hitCount: 5, label: 'Quina', prize: 4000.0),
        ],
      );

      final result = checkTicketUseCase.checkTicketAgainstDraw(
        ticket: ticket,
        draw: draw,
      );
      final gameResult = result.gameResults.single;

      expect(gameResult.matchedNumbers, [1, 2, 3, 4]);
      expect(gameResult.prizeBreakdown.quadraCount, 3);
      expect(gameResult.prizeBreakdown.countsByHit, {4: 3, 3: 4});
      expect(gameResult.secondaryMatchedNumbers, [1, 2, 3, 4, 5, 6]);
      expect(gameResult.secondaryPrizeBreakdown, isNotNull);
      expect(gameResult.secondaryPrizeBreakdown!.senaCount, 1);
      expect(gameResult.secondaryPrizeBreakdown!.quinaCount, 6);

      expect(result.totalSenas, 1);
      expect(result.totalQuinas, 6);
      expect(result.totalQuadras, 3);
      expect(
        result.grossPrize,
        (3 * 100.0 + 4 * 5.0) + (300000.0 + 6 * 4000.0),
      );
      expect(result.totalCountsByHit, {6: 1, 5: 6, 4: 3, 3: 4});
    });

    test('rejeita conferência entre modalidades incompatíveis', () {
      final quinaGame = TicketGame(
        id: 'q1',
        gameType: LotteryGameType.quina,
        numbers: [1, 2, 3, 4, 5],
      );
      final megaDraw = DrawResult(
        contestNumber: 3000,
        numbers: [1, 2, 3, 4, 5, 6],
        source: DrawSource.api,
      );

      expect(
        () => checkTicketUseCase.checkGame(game: quinaGame, draw: megaDraw),
        throwsArgumentError,
      );
    });

    test('simulação filtra apenas bilhetes e favoritos da modalidade informada', () {
      final megaTicket = Ticket(
        id: 'm1',
        startContest: 3100,
        games: [
          TicketGame(id: 'mg1', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );
      final duplaTicket = Ticket(
        id: 'd1',
        gameType: LotteryGameType.duplaSena,
        startContest: 2800,
        games: [
          TicketGame(
            id: 'dg1',
            gameType: LotteryGameType.duplaSena,
            numbers: [10, 20, 30, 40, 45, 50],
          ),
        ],
        amountPaid: 3.0,
        createdAt: now,
      );

      final favQuina = FavoriteGame(
        id: 'fq1',
        name: 'Quina',
        gameType: LotteryGameType.quina,
        numbers: [1, 10, 20, 40, 80],
        createdAt: now,
      );
      final favMega = FavoriteGame(
        id: 'fm1',
        name: 'Mega',
        numbers: [1, 2, 3, 4, 5, 6],
        createdAt: now,
      );

      final ticketResults = checkTicketUseCase.simulateDrawAgainstTickets(
        drawnNumbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [10, 20, 30, 40, 45, 50],
        tickets: [megaTicket, duplaTicket],
        gameType: LotteryGameType.duplaSena,
      );
      expect(ticketResults, hasLength(1));
      expect(ticketResults.single.ticket.id, 'd1');
      expect(ticketResults.single.totalSenas, 1);

      final favResults = checkTicketUseCase.simulateDrawAgainstFavorites(
        drawnNumbers: [1, 10, 20, 40, 80],
        favorites: [favQuina, favMega],
        gameType: LotteryGameType.quina,
      );
      expect(favResults, hasLength(1));
      expect(favResults.single.game.id, 'fq1');
      expect(favResults.single.hitCount, 5);
    });
  });

  group('HistoricalCheckUseCase multi-loteria', () {
    test('confere Lotomania com dezenas 00 e 99 sem overflow de bitmask', () {
      // Aposta de 00 a 49 (50 dezenas)
      final betNumbers = List.generate(50, (i) => i);

      final history = [
        // Concurso 1: 0 acertos (sorteadas 50..68 + 99 -> inclui 99 fora da aposta)
        DrawResult(
          contestNumber: 1,
          gameType: LotteryGameType.lotomania,
          numbers: [...List.generate(19, (i) => 50 + i), 99],
          source: DrawSource.api,
        ),
        // Concurso 2: 17 acertos (00..16 na aposta + 70, 71, 99 fora da aposta)
        DrawResult(
          contestNumber: 2,
          gameType: LotteryGameType.lotomania,
          numbers: [...List.generate(17, (i) => i), 70, 71, 99],
          source: DrawSource.api,
        ),
        // Concurso 3: 10 acertos (não premiado)
        DrawResult(
          contestNumber: 3,
          gameType: LotteryGameType.lotomania,
          numbers: [
            ...List.generate(10, (i) => i),
            ...List.generate(10, (i) => 80 + i),
          ],
          source: DrawSource.api,
        ),
        // Sorteio de outra modalidade deve ser ignorado
        DrawResult(
          contestNumber: 4,
          gameType: LotteryGameType.megaSena,
          numbers: [1, 2, 3, 4, 5, 6],
          source: DrawSource.api,
        ),
      ];

      final report = historicalCheckUseCase.checkAgainstHistory(
        betNumbers: betNumbers,
        history: history,
        gameType: LotteryGameType.lotomania,
      );

      expect(report.gameType, LotteryGameType.lotomania);
      expect(report.totalDrawsChecked, 3);
      expect(report.bestHitCount, 17);
      expect(report.winningMatches, hasLength(2));
      expect(
        report.winningMatches.map((m) => m.draw.contestNumber).toList(),
        [2, 1],
      );

      // Concurso 2: 17 acertos incluindo 00
      final match17 = report.winningMatches.first;
      expect(match17.hitCount, 17);
      expect(match17.matchedNumbers.first, 0);
      expect(match17.prizeBreakdown.countsByHit, {17: 1});

      // Concurso 1: 0 acertos (ganha na faixa de 0 acertos)
      final match0 = report.winningMatches.last;
      expect(match0.hitCount, 0);
      expect(match0.matchedNumbers, isEmpty);
      expect(match0.prizeBreakdown.countsByHit, {0: 1});

      expect(report.drawsByHitCount, {17: 1, 0: 1});
      expect(report.prizesByHitCount, {17: 1, 0: 1});
    });

    test('confere Quina com dezena 80 e faixas Duque/Terno/Quina', () {
      final history = [
        DrawResult(
          contestNumber: 6500,
          gameType: LotteryGameType.quina,
          numbers: [1, 2, 70, 75, 80], // 3 acertos (1, 2, 80)
          source: DrawSource.api,
        ),
        DrawResult(
          contestNumber: 6501,
          gameType: LotteryGameType.quina,
          numbers: [1, 10, 20, 30, 80], // 2 acertos (Duque: 1, 80)
          source: DrawSource.api,
        ),
      ];

      final report = historicalCheckUseCase.checkAgainstHistory(
        betNumbers: [1, 2, 3, 4, 80],
        history: history,
        gameType: LotteryGameType.quina,
      );

      expect(report.totalDrawsChecked, 2);
      expect(report.bestHitCount, 3);
      expect(report.winningMatches, hasLength(2));
      expect(report.winningMatches.first.matchedNumbers, [1, 80]);
      expect(report.winningMatches.last.matchedNumbers, [1, 2, 80]);
      expect(report.prizesByHitCount, {2: 1, 3: 1});
    });

    test('confere Dupla Sena considerando também o 2º sorteio', () {
      final history = [
        DrawResult(
          contestNumber: 2810,
          gameType: LotteryGameType.duplaSena,
          numbers: [20, 21, 22, 23, 24, 25], // 0 acertos no 1º sorteio
          secondaryNumbers: [1, 2, 3, 30, 40, 50], // 3 acertos (Terno) no 2º
          source: DrawSource.api,
        ),
      ];

      final report = historicalCheckUseCase.checkAgainstHistory(
        betNumbers: [1, 2, 3, 4, 5, 6],
        history: history,
        gameType: LotteryGameType.duplaSena,
      );

      expect(report.totalDrawsChecked, 1);
      expect(report.bestHitCount, 3);
      expect(report.winningMatches, hasLength(1));
      expect(report.winningMatches.single.hitCount, 0);
      expect(report.winningMatches.single.secondaryMatchedNumbers, [1, 2, 3]);
      expect(
        report.winningMatches.single.secondaryPrizeBreakdown?.countsByHit,
        {3: 1},
      );
      expect(report.prizesByHitCount, {3: 1});
    });
  });

  group('BulkGameParser multi-loteria', () {
    test('faz parsing de Lotofácil (15 dezenas de 01 a 25) e rejeita fora da faixa', () {
      const input = '''
Jogo 1: 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15
01 02 03 04 05 06 07 08 09 10 11 12 13 14 26
01 02 03 04 05 06 07 08 09 10 11 12 13 14
''';

      final result = bulkGameParser.parse(
        input,
        gameType: LotteryGameType.lotofacil,
      );

      expect(result.validGames, hasLength(1));
      expect(result.validGames.single.gameType, LotteryGameType.lotofacil);
      expect(
        result.validGames.single.numbers,
        List.generate(15, (i) => i + 1),
      );
      expect(result.errors, hasLength(2));
      expect(result.errors[0].message, contains('01 a 25'));
      expect(result.errors[1].message, contains('mínimo 15'));
    });

    test('faz parsing de Lotomania (50 dezenas incluindo 00 e 99)', () {
      final validLine = List.generate(
        50,
        (i) => (i == 49 ? 99 : i).toString().padLeft(2, '0'),
      ).join(' ');
      final shortLine = List.generate(
        49,
        (i) => i.toString().padLeft(2, '0'),
      ).join(' ');
      final outOfRangeLine = [
        ...List.generate(49, (i) => i.toString().padLeft(2, '0')),
        '100',
      ].join(' ');

      final result = bulkGameParser.parse(
        '$validLine\n$shortLine\n$outOfRangeLine',
        gameType: LotteryGameType.lotomania,
      );

      expect(result.validGames, hasLength(1));
      expect(result.validGames.single.gameType, LotteryGameType.lotomania);
      expect(result.validGames.single.numbers.first, 0);
      expect(result.validGames.single.numbers.last, 99);
      expect(result.validGames.single.numbers, hasLength(50));

      expect(result.errors, hasLength(2));
      expect(result.errors[0].message, contains('exatamente 50'));
      expect(result.errors[1].message, contains('00 a 99'));
    });
  });

  group('FinancialSummaryUseCase multi-loteria', () {
    test('calcula consolidado e resumo por modalidade sem colisão de concurso', () {
      final megaTicket = Ticket(
        id: 't-mega',
        gameType: LotteryGameType.megaSena,
        startContest: 2800,
        games: [
          TicketGame(id: 'g-m', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );

      final lotofacilTicket = Ticket(
        id: 't-loto',
        gameType: LotteryGameType.lotofacil,
        startContest: 2800, // Mesmo número de concurso da Mega-Sena!
        games: [
          TicketGame(
            id: 'g-l',
            gameType: LotteryGameType.lotofacil,
            numbers: List.generate(15, (i) => i + 1),
          ),
        ],
        amountPaid: 3.5,
        createdAt: now,
      );

      final quinaPendingTicket = Ticket(
        id: 't-quina',
        gameType: LotteryGameType.quina,
        startContest: 6600,
        games: [
          TicketGame(
            id: 'g-q',
            gameType: LotteryGameType.quina,
            numbers: [1, 2, 3, 4, 80],
          ),
        ],
        amountPaid: 3.0,
        createdAt: now,
      );

      final drawsByKey = <(LotteryGameType, int), DrawResult>{
        (LotteryGameType.megaSena, 2800): DrawResult(
          contestNumber: 2800,
          gameType: LotteryGameType.megaSena,
          numbers: [1, 2, 3, 4, 50, 60], // Quadra
          source: DrawSource.api,
          quadraPrize: 900.0,
        ),
        (LotteryGameType.lotofacil, 2800): DrawResult(
          contestNumber: 2800,
          gameType: LotteryGameType.lotofacil,
          numbers: List.generate(15, (i) => i + 1), // 15 acertos
          source: DrawSource.api,
          prizeTiers: const [
            PrizeTierResult(
              tier: 1,
              hitCount: 15,
              label: '15 acertos',
              winners: 1,
              prize: 1500000.0,
            ),
          ],
        ),
      };

      final total = financialSummaryUseCase.calculateMultiLottery(
        tickets: [megaTicket, lotofacilTicket, quinaPendingTicket],
        drawsByKey: drawsByKey,
      );

      expect(total.totalTickets, 3);
      expect(total.checkedContestsCount, 2);
      expect(total.pendingContestsCount, 1);
      expect(total.totalSpent, closeTo(12.5, 1e-9));
      expect(total.totalWon, closeTo(1500900.0, 1e-9));
      expect(total.totalQuadras, 1);

      final byGameType = financialSummaryUseCase.calculateByGameType(
        tickets: [megaTicket, lotofacilTicket, quinaPendingTicket],
        drawsByKey: drawsByKey,
      );

      expect(
        byGameType.keys.toList(),
        [
          LotteryGameType.megaSena,
          LotteryGameType.lotofacil,
          LotteryGameType.quina,
        ],
      );

      final megaSummary = byGameType[LotteryGameType.megaSena]!;
      expect(megaSummary.totalTickets, 1);
      expect(megaSummary.totalSpent, 6.0);
      expect(megaSummary.totalWon, 900.0);
      expect(megaSummary.totalQuadras, 1);

      final lotoSummary = byGameType[LotteryGameType.lotofacil]!;
      expect(lotoSummary.totalTickets, 1);
      expect(lotoSummary.totalSpent, 3.5);
      expect(lotoSummary.totalWon, 1500000.0);
      expect(lotoSummary.totalSenas, 0);

      final quinaSummary = byGameType[LotteryGameType.quina]!;
      expect(quinaSummary.totalTickets, 1);
      expect(quinaSummary.checkedContestsCount, 0);
      expect(quinaSummary.pendingContestsCount, 1);
      expect(quinaSummary.totalSpent, 3.0);
      expect(quinaSummary.totalWon, 0.0);
    });
  });
}
