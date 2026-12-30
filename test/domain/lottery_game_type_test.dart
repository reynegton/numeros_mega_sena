import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/check_result.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';

void main() {
  group('LotteryGameType & LotterySpec', () {
    test('expõe apiSlug e faz round-trip com fromSlug e tryFromSlug', () {
      const expectedSlugs = {
        LotteryGameType.megaSena: 'megasena',
        LotteryGameType.lotofacil: 'lotofacil',
        LotteryGameType.quina: 'quina',
        LotteryGameType.lotomania: 'lotomania',
        LotteryGameType.duplaSena: 'duplasena',
      };

      for (final entry in expectedSlugs.entries) {
        expect(entry.key.apiSlug, entry.value);
        expect(LotteryGameType.fromSlug(entry.value), entry.key);
        expect(LotteryGameType.tryFromSlug(entry.value), entry.key);
        expect(LotteryGameType.tryFromSlug(entry.key.name), entry.key);
      }

      expect(
        LotteryGameType.tryFromSlug('mega-sena'),
        LotteryGameType.megaSena,
      );
      expect(
        LotteryGameType.tryFromSlug('Lotofácil'),
        LotteryGameType.lotofacil,
      );
      expect(
        LotteryGameType.tryFromSlug('Dupla_Sena'),
        LotteryGameType.duplaSena,
      );
      expect(LotteryGameType.tryFromSlug(null), isNull);
      expect(LotteryGameType.tryFromSlug('   '), isNull);
      expect(LotteryGameType.tryFromSlug('timemania'), isNull);
      expect(() => LotteryGameType.fromSlug('invalida'), throwsArgumentError);
    });

    test('especificações oficiais da Onda 1 para todas as 5 modalidades', () {
      final mega = LotteryGameType.megaSena.spec;
      expect(mega.displayName, 'Mega-Sena');
      expect(mega.minBall, 1);
      expect(mega.maxBall, 60);
      expect(mega.drawnCount, 6);
      expect(mega.minBetNumbers, 6);
      expect(mega.maxBetNumbers, 20);
      expect(mega.hasSecondaryDraw, isFalse);
      expect(mega.defaultSimpleBetPrice, 6.0);
      expect(mega.teimosinhaPresets, [2, 3, 4, 6, 8, 9, 12]);
      expect(mega.gridColumnsDesktop, 10);
      expect(mega.gridColumnsMobile, 6);
      expect(mega.supportsCompactHistory, isTrue);
      expect(mega.prizeTiers.map((t) => (t.tier, t.hitCount, t.label, t.canAccumulate)), [
        (1, 6, 'Sena', true),
        (2, 5, 'Quina', false),
        (3, 4, 'Quadra', false),
      ]);

      final lotofacil = LotteryGameType.lotofacil.spec;
      expect(lotofacil.displayName, 'Lotofácil');
      expect(lotofacil.minBall, 1);
      expect(lotofacil.maxBall, 25);
      expect(lotofacil.drawnCount, 15);
      expect(lotofacil.minBetNumbers, 15);
      expect(lotofacil.maxBetNumbers, 20);
      expect(lotofacil.hasSecondaryDraw, isFalse);
      expect(lotofacil.defaultSimpleBetPrice, 3.5);
      expect(lotofacil.teimosinhaPresets, [3, 6, 12, 18, 24]);
      expect(lotofacil.gridColumnsDesktop, 5);
      expect(lotofacil.gridColumnsMobile, 5);
      expect(lotofacil.supportsCompactHistory, isFalse);
      expect(
        lotofacil.prizeTiers.map((t) => (t.tier, t.hitCount, t.label, t.canAccumulate)),
        [
          (1, 15, '15 acertos', true),
          (2, 14, '14 acertos', false),
          (3, 13, '13 acertos', false),
          (4, 12, '12 acertos', false),
          (5, 11, '11 acertos', false),
        ],
      );

      final quina = LotteryGameType.quina.spec;
      expect(quina.displayName, 'Quina');
      expect(quina.minBall, 1);
      expect(quina.maxBall, 80);
      expect(quina.drawnCount, 5);
      expect(quina.minBetNumbers, 5);
      expect(quina.maxBetNumbers, 15);
      expect(quina.hasSecondaryDraw, isFalse);
      expect(quina.defaultSimpleBetPrice, 3.0);
      expect(quina.teimosinhaPresets, [3, 6, 12, 18, 24]);
      expect(quina.gridColumnsDesktop, 10);
      expect(quina.gridColumnsMobile, 8);
      expect(quina.supportsCompactHistory, isFalse);
      expect(quina.prizeTiers.map((t) => (t.tier, t.hitCount, t.label, t.canAccumulate)), [
        (1, 5, 'Quina', true),
        (2, 4, 'Quadra', false),
        (3, 3, 'Terno', false),
        (4, 2, 'Duque', false),
      ]);

      final lotomania = LotteryGameType.lotomania.spec;
      expect(lotomania.displayName, 'Lotomania');
      expect(lotomania.minBall, 0);
      expect(lotomania.maxBall, 99);
      expect(lotomania.drawnCount, 20);
      expect(lotomania.minBetNumbers, 50);
      expect(lotomania.maxBetNumbers, 50);
      expect(lotomania.hasSecondaryDraw, isFalse);
      expect(lotomania.defaultSimpleBetPrice, 3.0);
      expect(lotomania.teimosinhaPresets, [2, 4, 8]);
      expect(lotomania.gridColumnsDesktop, 10);
      expect(lotomania.gridColumnsMobile, 6);
      expect(lotomania.supportsCompactHistory, isFalse);
      expect(
        lotomania.prizeTiers.map((t) => (t.tier, t.hitCount, t.label, t.canAccumulate)),
        [
          (1, 20, '20 acertos', true),
          (2, 19, '19 acertos', false),
          (3, 18, '18 acertos', false),
          (4, 17, '17 acertos', false),
          (5, 16, '16 acertos', false),
          (6, 15, '15 acertos', false),
          (7, 0, '0 acertos', false),
        ],
      );

      final dupla = LotteryGameType.duplaSena.spec;
      expect(dupla.displayName, 'Dupla Sena');
      expect(dupla.minBall, 1);
      expect(dupla.maxBall, 50);
      expect(dupla.drawnCount, 6);
      expect(dupla.minBetNumbers, 6);
      expect(dupla.maxBetNumbers, 15);
      expect(dupla.hasSecondaryDraw, isTrue);
      expect(dupla.defaultSimpleBetPrice, 3.0);
      expect(dupla.teimosinhaPresets, [2, 4, 8, 12]);
      expect(dupla.gridColumnsDesktop, 10);
      expect(dupla.gridColumnsMobile, 5);
      expect(dupla.supportsCompactHistory, isFalse);
      expect(dupla.prizeTiers.map((t) => (t.tier, t.hitCount, t.label, t.canAccumulate)), [
        (1, 6, 'Sena', true),
        (2, 5, 'Quina', false),
        (3, 4, 'Quadra', false),
        (4, 3, 'Terno', false),
      ]);
    });

    test('helpers isValidBall e isValidBetSize respeitam os limites', () {
      final lotomania = LotteryGameType.lotomania.spec;
      expect(lotomania.isValidBall(0), isTrue);
      expect(lotomania.isValidBall(99), isTrue);
      expect(lotomania.isValidBall(-1), isFalse);
      expect(lotomania.isValidBall(100), isFalse);
      expect(lotomania.isValidBetSize(50), isTrue);
      expect(lotomania.isValidBetSize(49), isFalse);
      expect(lotomania.isValidBetSize(51), isFalse);
    });
  });

  group('Validação multi-modalidade em Ticket, TicketGame, FavoriteGame e DrawResult', () {
    final now = DateTime(2026, 12, 30);

    test('Lotomania aceita 50 dezenas de 00 a 99 e sorteio com 20 dezenas', () {
      final betNumbers = List.generate(50, (i) => 99 - i); // 50..99 fora de ordem
      final game = TicketGame(
        id: 'lm-g1',
        gameType: LotteryGameType.lotomania,
        numbers: betNumbers,
      );
      expect(game.gameType, LotteryGameType.lotomania);
      expect(game.numbers.length, 50);
      expect(game.numbers.first, 50);
      expect(game.numbers.last, 99);

      // Inclui dezena 0 (00)
      final betWithZero = [0, ...List.generate(49, (i) => i + 1)];
      final gameWithZero = TicketGame(
        id: 'lm-g2',
        gameType: LotteryGameType.lotomania,
        numbers: betWithZero,
      );
      expect(gameWithZero.numbers.first, 0);

      // Rejeita tamanho != 50 ou bola 100
      expect(
        () => TicketGame(
          id: 'bad-len',
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(49, (i) => i),
        ),
        throwsArgumentError,
      );
      expect(
        () => TicketGame(
          id: 'bad-ball',
          gameType: LotteryGameType.lotomania,
          numbers: [...List.generate(49, (i) => i), 100],
        ),
        throwsArgumentError,
      );

      final draw = DrawResult(
        contestNumber: 2700,
        gameType: LotteryGameType.lotomania,
        numbers: [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 99],
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 20,
            label: '20 acertos',
            winners: 0,
            prize: 0.0,
          ),
          PrizeTierResult(
            tier: 7,
            hitCount: 0,
            label: '0 acertos',
            winners: 2,
            prize: 120000.0,
          ),
        ],
      );
      expect(draw.numbers.length, 20);
      expect(draw.numbers.first, 0);
      expect(draw.numbers.last, 99);
      expect(draw.hasPrizeBreakdown, isTrue);
      expect(draw.effectivePrizeTiers.length, 2);
    });

    test('Lotofácil valida 15 a 20 dezenas de 1 a 25 e sorteio de 15 dezenas', () {
      final game15 = TicketGame(
        id: 'lf-15',
        gameType: LotteryGameType.lotofacil,
        numbers: List.generate(15, (i) => 15 - i),
      );
      expect(game15.numbers, List.generate(15, (i) => i + 1));

      final game20 = TicketGame(
        id: 'lf-20',
        gameType: LotteryGameType.lotofacil,
        numbers: List.generate(20, (i) => i + 1),
      );
      expect(game20.numbers.length, 20);

      expect(
        () => TicketGame(
          id: 'lf-14',
          gameType: LotteryGameType.lotofacil,
          numbers: List.generate(14, (i) => i + 1),
        ),
        throwsArgumentError,
      );
      expect(
        () => TicketGame(
          id: 'lf-ball26',
          gameType: LotteryGameType.lotofacil,
          numbers: [...List.generate(14, (i) => i + 1), 26],
        ),
        throwsArgumentError,
      );

      final draw = DrawResult(
        contestNumber: 3300,
        gameType: LotteryGameType.lotofacil,
        numbers: List.generate(15, (i) => i + 1),
        source: DrawSource.api,
      );
      expect(draw.numbers.length, 15);
      expect(draw.hasPrizeBreakdown, isFalse);
      expect(draw.effectivePrizeTiers, isEmpty);
    });

    test('Quina valida 5 a 15 dezenas de 1 a 80 e sorteio de 5 dezenas', () {
      final game5 = TicketGame(
        id: 'qn-5',
        gameType: LotteryGameType.quina,
        numbers: [80, 1, 42, 17, 63],
      );
      expect(game5.numbers, [1, 17, 42, 63, 80]);

      final game15 = TicketGame(
        id: 'qn-15',
        gameType: LotteryGameType.quina,
        numbers: List.generate(15, (i) => i + 66),
      );
      expect(game15.numbers.length, 15);

      expect(
        () => TicketGame(
          id: 'qn-4',
          gameType: LotteryGameType.quina,
          numbers: [1, 2, 3, 4],
        ),
        throwsArgumentError,
      );
      expect(
        () => TicketGame(
          id: 'qn-ball81',
          gameType: LotteryGameType.quina,
          numbers: [1, 2, 3, 4, 81],
        ),
        throwsArgumentError,
      );

      final draw = DrawResult.manualProvisional(
        contestNumber: 6600,
        gameType: LotteryGameType.quina,
        numbers: [5, 19, 44, 62, 80],
      );
      expect(draw.numbers, [5, 19, 44, 62, 80]);
    });

    test('Dupla Sena suporta secondaryNumbers, secondaryPrizeTiers e validação 1..50', () {
      final draw = DrawResult(
        contestNumber: 2800,
        gameType: LotteryGameType.duplaSena,
        numbers: [50, 12, 3, 27, 41, 8],
        secondaryNumbers: [49, 2, 15, 30, 44, 7],
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 0,
            prize: 0.0,
          ),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 1,
            prize: 150000.0,
          ),
        ],
      );

      expect(draw.numbers, [3, 8, 12, 27, 41, 50]);
      expect(draw.secondaryNumbers, [2, 7, 15, 30, 44, 49]);
      expect(draw.hasPrizeBreakdown, isTrue);

      // Dezena > 50 deve falhar no 1º ou 2º sorteio da Dupla Sena
      expect(
        () => DrawResult(
          contestNumber: 2801,
          gameType: LotteryGameType.duplaSena,
          numbers: [1, 2, 3, 4, 5, 6],
          secondaryNumbers: [1, 2, 3, 4, 5, 51],
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );

      final sim = DrawResult.simulation(
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [7, 8, 9, 10, 11, 12],
      );
      expect(sim.isSimulation, isTrue);
      expect(sim.contestNumber, 0);
      expect(sim.secondaryNumbers, [7, 8, 9, 10, 11, 12]);
    });

    test('Ticket rejeita jogos com gameType diferente do bilhete e FavoriteGame propaga gameType', () {
      expect(
        () => Ticket(
          id: 'tk-mismatch',
          gameType: LotteryGameType.quina,
          startContest: 100,
          games: [
            TicketGame(
              id: 'g1',
              numbers: [1, 2, 3, 4, 5, 6],
            ),
          ],
          amountPaid: 3.0,
          createdAt: now,
        ),
        throwsArgumentError,
      );

      final favQuina = FavoriteGame(
        id: 'fav-qn',
        name: 'Quina da sorte',
        gameType: LotteryGameType.quina,
        numbers: [77, 12, 3, 45, 68],
        createdAt: now,
      );
      expect(favQuina.gameType, LotteryGameType.quina);
      expect(favQuina.numbers, [3, 12, 45, 68, 77]);

      final converted = favQuina.toTicket(
        ticketId: 'tk-qn',
        gameId: 'gm-qn',
        startContest: 6600,
        amountPaid: 3.0,
        createdAt: now,
      );
      expect(converted.gameType, LotteryGameType.quina);
      expect(converted.games.single.gameType, LotteryGameType.quina);
      expect(converted.games.single.numbers, [3, 12, 45, 68, 77]);
    });

    test('Compatibilidade retroativa com default megaSena e campos legados', () {
      final draw = DrawResult(
        contestNumber: 3000,
        numbers: [1, 2, 3, 4, 5, 6],
        source: DrawSource.api,
        senaPrize: 1000000.0,
        quinaPrize: 50000.0,
        quadraPrize: 1000.0,
        senaWinners: 1,
        quinaWinners: 10,
        quadraWinners: 100,
      );
      expect(draw.gameType, LotteryGameType.megaSena);
      expect(draw.hasPrizeBreakdown, isTrue);
      expect(draw.effectivePrizeTiers.length, 3);
      expect(draw.effectivePrizeTiers.first.label, 'Sena');
      expect(draw.effectivePrizeTiers.first.prize, 1000000.0);
      expect(draw.effectivePrizeTiers.first.winners, 1);

      final ticket = Ticket(
        id: 'tk-default',
        startContest: 3000,
        games: [
          TicketGame(id: 'g-default', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );
      expect(ticket.gameType, LotteryGameType.megaSena);
      expect(ticket.games.single.gameType, LotteryGameType.megaSena);

      final fav = FavoriteGame(
        id: 'fav-default',
        name: 'Mega padrão',
        numbers: [1, 2, 3, 4, 5, 6],
        createdAt: now,
      );
      expect(fav.gameType, LotteryGameType.megaSena);

      final gameResult = GameCheckResult(
        game: ticket.games.single,
        matchedNumbers: [1, 2, 3, 4],
        prizeBreakdown: const PrizeBreakdown(
          countsByHit: {0: 1},
          grossPrize: 100.0,
        ),
        secondaryMatchedNumbers: const [5, 6],
        secondaryPrizeBreakdown: const PrizeBreakdown(
          countsByHit: {2: 1},
          grossPrize: 50.0,
        ),
      );
      expect(gameResult.isWinner, isTrue);
      expect(gameResult.secondaryHitCount, 2);

      final ticketCheck = TicketContestCheckResult(
        ticket: ticket,
        drawResult: draw,
        gameResults: [gameResult],
      );
      expect(ticketCheck.hasAnyWin, isTrue);
      expect(ticketCheck.grossPrize, 150.0);
      expect(ticketCheck.totalCountsByHit, {0: 1, 2: 1});
    });

    test('DrawResult.hasPrizeBreakdown considera 2º sorteio e ignora tiers sem valor', () {
      final onlySecondaryPrize = DrawResult(
        contestNumber: 2802,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [7, 8, 9, 10, 11, 12],
        source: DrawSource.api,
        prizeTiers: null,
        secondaryPrizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 1,
            prize: 500000.0,
          ),
        ],
      );
      expect(onlySecondaryPrize.hasPrizeBreakdown, isTrue);

      final primaryNullPrizeSecondaryHasPrize = DrawResult(
        contestNumber: 2803,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [7, 8, 9, 10, 11, 12],
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 0,
            prize: null,
          ),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(
            tier: 2,
            hitCount: 5,
            label: 'Quina',
            winners: 3,
            prize: 4200.0,
          ),
        ],
      );
      expect(primaryNullPrizeSecondaryHasPrize.hasPrizeBreakdown, isTrue);

      final bothNullPrizes = DrawResult(
        contestNumber: 2804,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [7, 8, 9, 10, 11, 12],
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 0,
            prize: null,
          ),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(
            tier: 1,
            hitCount: 6,
            label: 'Sena',
            winners: 0,
            prize: null,
          ),
        ],
      );
      expect(bothNullPrizes.hasPrizeBreakdown, isFalse);
    });

    test('DrawResult valida drawOrder preservando ordem e rejeita numbers/drawOrder fora da spec', () {
      final lotomaniaOrder = [
        99, 0, 50, 12, 87, 3, 44, 71, 19, 65,
        2, 33, 88, 10, 54, 76, 21, 90, 8, 41,
      ];
      final draw = DrawResult(
        contestNumber: 2701,
        gameType: LotteryGameType.lotomania,
        numbers: lotomaniaOrder,
        drawOrder: lotomaniaOrder,
        source: DrawSource.api,
      );
      expect(draw.drawOrder, lotomaniaOrder);
      expect(draw.numbers, List<int>.from(lotomaniaOrder)..sort());

      // Rejeita drawOrder com quantidade inválida (19 dezenas na Lotomania)
      expect(
        () => DrawResult(
          contestNumber: 2702,
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(20, (i) => i),
          drawOrder: List.generate(19, (i) => i),
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );

      // Rejeita drawOrder com bola fora da faixa (100 na Lotomania)
      expect(
        () => DrawResult(
          contestNumber: 2703,
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(20, (i) => i),
          drawOrder: [...List.generate(19, (i) => i), 100],
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );

      // Rejeita drawOrder com dezena repetida
      expect(
        () => DrawResult(
          contestNumber: 2704,
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(20, (i) => i),
          drawOrder: [...List.generate(19, (i) => i), 0],
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );

      // Rejeita numbers com quantidade inválida (19 dezenas na Lotomania)
      expect(
        () => DrawResult(
          contestNumber: 2705,
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(19, (i) => i),
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );

      // Rejeita numbers com bola fora da faixa (100 na Lotomania)
      expect(
        () => DrawResult(
          contestNumber: 2706,
          gameType: LotteryGameType.lotomania,
          numbers: [...List.generate(19, (i) => i), 100],
          source: DrawSource.api,
        ),
        throwsArgumentError,
      );
    });

    test('GameCheckResult e TicketContestCheckResult consolidam 1º e 2º sorteios, warnings e rateio pendente', () {
      final duplaTicket = Ticket(
        id: 'tk-dupla',
        gameType: LotteryGameType.duplaSena,
        startContest: 2810,
        games: [
          TicketGame(
            id: 'g1',
            gameType: LotteryGameType.duplaSena,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
          TicketGame(
            id: 'g2',
            gameType: LotteryGameType.duplaSena,
            numbers: [10, 11, 12, 13, 14, 15],
          ),
        ],
        amountPaid: 6.0,
        createdAt: now,
      );

      final duplaDrawWithRateio = DrawResult(
        contestNumber: 2810,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 50],
        secondaryNumbers: [10, 11, 12, 13, 14, 15],
        source: DrawSource.api,
        prizeTiers: const [
          PrizeTierResult(tier: 2, hitCount: 5, label: 'Quina', prize: 5000.0),
          PrizeTierResult(tier: 3, hitCount: 4, label: 'Quadra', prize: 200.0),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 0.0),
          PrizeTierResult(tier: 3, hitCount: 4, label: 'Quadra', prize: 150.0),
        ],
      );

      // a) Apenas secondaryPrizeBreakdown é vencedor em g2
      final g1Result = GameCheckResult(
        game: duplaTicket.games[0],
        matchedNumbers: const [1, 2, 3, 4, 5],
        prizeBreakdown: const PrizeBreakdown(
          quinaCount: 1,
          quadraCount: 2,
          grossPrize: 5400.0,
          countsByHit: {5: 1, 4: 2},
        ),
        secondaryMatchedNumbers: const [10, 11, 12, 13],
        secondaryPrizeBreakdown: const PrizeBreakdown(
          quadraCount: 1,
          grossPrize: 150.0,
          countsByHit: {4: 1},
        ),
      );
      final g2OnlySecondaryWinner = GameCheckResult(
        game: duplaTicket.games[1],
        matchedNumbers: const [],
        prizeBreakdown: const PrizeBreakdown(grossPrize: 0.0),
        secondaryMatchedNumbers: const [10, 11, 12, 13, 14, 15],
        secondaryPrizeBreakdown: const PrizeBreakdown(
          senaCount: 1,
          quinaCount: 2,
          quadraCount: 3,
          grossPrize: 0.0,
          senaAccumulatedWarning: true,
          countsByHit: {6: 1, 5: 2, 4: 3},
        ),
      );

      expect(g2OnlySecondaryWinner.isWinner, isTrue);

      // Apenas o 2º sorteio venceu no bilhete isolado
      final onlySecondaryTicketCheck = TicketContestCheckResult(
        ticket: Ticket(
          id: 'tk-dupla-sec',
          gameType: LotteryGameType.duplaSena,
          startContest: 2810,
          games: [duplaTicket.games[1]],
          amountPaid: 3.0,
          createdAt: now,
        ),
        drawResult: duplaDrawWithRateio,
        gameResults: [g2OnlySecondaryWinner],
      );
      expect(onlySecondaryTicketCheck.hasAnyWin, isTrue);
      // b) Warning de Sena acumulada apenas no 2º sorteio
      expect(onlySecondaryTicketCheck.hasSenaAccumulatedWarning, isTrue);

      // c) totalSenas, totalQuinas, totalQuadras somando 1º e 2º sorteios
      final combinedCheck = TicketContestCheckResult(
        ticket: duplaTicket,
        drawResult: duplaDrawWithRateio,
        gameResults: [g1Result, g2OnlySecondaryWinner],
      );
      expect(combinedCheck.totalSenas, 1);
      expect(combinedCheck.totalQuinas, 3);
      expect(combinedCheck.totalQuadras, 6);
      expect(combinedCheck.grossPrize, 5550.0);
      expect(combinedCheck.hasSenaAccumulatedWarning, isTrue);
      expect(combinedCheck.totalCountsByHit, {6: 1, 5: 3, 4: 6});

      // d) Vitória via countsByHit / secondaryPrizeBreakdown sem rateio -> grossPrize null e pendente
      final lotomaniaTicket = Ticket(
        id: 'tk-lm-pending',
        gameType: LotteryGameType.lotomania,
        startContest: 2710,
        games: [
          TicketGame(
            id: 'g-lm',
            gameType: LotteryGameType.lotomania,
            numbers: List.generate(50, (i) => i),
          ),
        ],
        amountPaid: 3.0,
        createdAt: now,
      );
      final lotomaniaDrawNoRateio = DrawResult(
        contestNumber: 2710,
        gameType: LotteryGameType.lotomania,
        numbers: List.generate(20, (i) => i + 50),
        source: DrawSource.manual,
      );
      final lotomaniaCheck = TicketContestCheckResult(
        ticket: lotomaniaTicket,
        drawResult: lotomaniaDrawNoRateio,
        gameResults: [
          GameCheckResult(
            game: lotomaniaTicket.games.single,
            matchedNumbers: const [],
            prizeBreakdown: const PrizeBreakdown(
              countsByHit: {0: 1},
              grossPrize: null,
            ),
          ),
        ],
      );
      expect(lotomaniaCheck.hasAnyWin, isTrue);
      expect(lotomaniaCheck.grossPrize, isNull);
      expect(lotomaniaCheck.mySharePrize, isNull);
      expect(lotomaniaCheck.isPendingOfficialRateio, isTrue);

      final duplaDrawNoRateio = DrawResult.manualProvisional(
        contestNumber: 2811,
        gameType: LotteryGameType.duplaSena,
        numbers: [1, 2, 3, 4, 5, 6],
        secondaryNumbers: [10, 11, 12, 13, 14, 15],
      );
      final duplaPendingCheck = TicketContestCheckResult(
        ticket: Ticket(
          id: 'tk-dupla-pending',
          gameType: LotteryGameType.duplaSena,
          startContest: 2811,
          games: [duplaTicket.games[1]],
          amountPaid: 3.0,
          createdAt: now,
        ),
        drawResult: duplaDrawNoRateio,
        gameResults: [
          GameCheckResult(
            game: duplaTicket.games[1],
            matchedNumbers: const [],
            prizeBreakdown: const PrizeBreakdown(),
            secondaryMatchedNumbers: const [10, 11, 12],
            secondaryPrizeBreakdown: const PrizeBreakdown(
              countsByHit: {3: 1},
              grossPrize: null,
            ),
          ),
        ],
      );
      expect(duplaPendingCheck.hasAnyWin, isTrue);
      expect(duplaPendingCheck.grossPrize, isNull);
      expect(duplaPendingCheck.isPendingOfficialRateio, isTrue);
    });
  });
}
