import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/draws/view_models/draws_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/favorites/view_models/favorites_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/finance/view_models/finance_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/history/view_models/history_check_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/settings/view_models/settings_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/tickets/view_models/tickets_view_model.dart';

class _MultiLotteryFakeApiService extends LotteryApiService {
  _MultiLotteryFakeApiService({
    this.latestByType = const {},
    this.byKey = const {},
    this.onFetchLatest,
    this.onFetchByContest,
  });

  final Map<LotteryGameType, DrawResult> latestByType;
  final Map<(LotteryGameType, int), DrawResult> byKey;
  final Future<DrawResult> Function(LotteryGameType gameType)? onFetchLatest;
  final Future<DrawResult> Function(
    int contestNumber,
    LotteryGameType gameType,
  )?
  onFetchByContest;
  final List<(String method, LotteryGameType gameType, int? contest)> calls =
      [];

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    calls.add(('fetchLatest', gameType, null));
    if (onFetchLatest != null) {
      return onFetchLatest!(gameType);
    }
    final draw = latestByType[gameType];
    if (draw == null) {
      throw LotteryApiException(
        message: 'Sem mock para ${gameType.apiSlug}',
        errorsByProvider: const {},
      );
    }
    return draw;
  }

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    calls.add(('fetchByContest', gameType, contestNumber));
    if (onFetchByContest != null) {
      return onFetchByContest!(contestNumber, gameType);
    }
    final draw = byKey[(gameType, contestNumber)];
    if (draw == null) {
      throw LotteryApiException(
        message: 'Concurso $contestNumber de ${gameType.apiSlug} não mockado',
        errorsByProvider: const {},
      );
    }
    return draw;
  }

  @override
  Future<List<DrawResult>> fetchFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    calls.add(('fetchFullCompactHistory', gameType, null));
    return const [];
  }
}

class _FailingSettingsRepository extends SettingsRepository {
  _FailingSettingsRepository(
    super.db, {
    this.allPricesStream,
    this.throwOnSetPriceFor = false,
  });

  final Stream<Map<LotteryGameType, double>>? allPricesStream;
  final bool throwOnSetPriceFor;

  @override
  Stream<Map<LotteryGameType, double>> watchAllSimpleBetPrices() =>
      allPricesStream ?? super.watchAllSimpleBetPrices();

  @override
  Future<void> setSimpleBetPriceFor(
    LotteryGameType gameType,
    double price,
  ) async {
    if (throwOnSetPriceFor) {
      throw StateError('falha simulada ao salvar preço de ${gameType.apiSlug}');
    }
    await super.setSimpleBetPriceFor(gameType, price);
  }
}

Future<void> _pumpEventQueue() => Future<void>.delayed(Duration.zero);

List<int> _lotomania50() => List<int>.generate(50, (i) => i);
List<int> _lotomania20() => List<int>.generate(20, (i) => i);

void main() {
  late AppDatabase db;
  late _MultiLotteryFakeApiService fakeApi;
  late DrawRepository drawRepository;
  late TicketRepository ticketRepository;
  late FavoriteGameRepository favoriteRepository;
  late SettingsRepository settingsRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeApi = _MultiLotteryFakeApiService(
      latestByType: {
        LotteryGameType.megaSena: DrawResult(
          contestNumber: 2850,
          numbers: const [1, 2, 3, 4, 5, 6],
          source: DrawSource.api,
          gameType: LotteryGameType.megaSena,
          nextContestNumber: 2851,
        ),
        LotteryGameType.lotofacil: DrawResult(
          contestNumber: 3300,
          numbers: List<int>.generate(15, (i) => i + 1),
          source: DrawSource.api,
          gameType: LotteryGameType.lotofacil,
          nextContestNumber: 3301,
          prizeTiers: const [
            PrizeTierResult(
              tier: 1,
              hitCount: 15,
              label: '15 acertos',
              winners: 1,
              prize: 1500000.0,
            ),
            PrizeTierResult(
              tier: 5,
              hitCount: 11,
              label: '11 acertos',
              winners: 10000,
              prize: 6.0,
            ),
          ],
        ),
        LotteryGameType.quina: DrawResult(
          contestNumber: 6600,
          numbers: const [5, 10, 15, 20, 25],
          source: DrawSource.api,
          gameType: LotteryGameType.quina,
          nextContestNumber: 6601,
        ),
        LotteryGameType.lotomania: DrawResult(
          contestNumber: 2700,
          numbers: _lotomania20(),
          source: DrawSource.api,
          gameType: LotteryGameType.lotomania,
          nextContestNumber: 2701,
        ),
        LotteryGameType.duplaSena: DrawResult(
          contestNumber: 2800,
          numbers: const [1, 10, 20, 30, 40, 50],
          secondaryNumbers: const [2, 12, 22, 32, 42, 48],
          source: DrawSource.api,
          gameType: LotteryGameType.duplaSena,
          nextContestNumber: 2801,
        ),
      },
      byKey: {
        (LotteryGameType.quina, 6500): DrawResult(
          contestNumber: 6500,
          numbers: const [1, 2, 3, 4, 5],
          source: DrawSource.api,
          gameType: LotteryGameType.quina,
          prizeTiers: const [
            PrizeTierResult(
              tier: 1,
              hitCount: 5,
              label: 'Quina',
              winners: 2,
              prize: 500000.0,
            ),
          ],
        ),
      },
    );
    drawRepository = DrawRepository(db: db, apiService: fakeApi);
    ticketRepository = TicketRepository(db);
    favoriteRepository = FavoriteGameRepository(db);
    settingsRepository = SettingsRepository(db);
  });

  tearDown(() async {
    await drawRepository.dispose();
    await db.close();
  });

  group('DashboardViewModel multi-loteria', () {
    test(
      'syncAllLatest popula latestDrawsByGameType e latestContestResults confere cada bilhete pela sua modalidade',
      () async {
        final vm = DashboardViewModel(
          drawRepository: drawRepository,
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);

        await ticketRepository.saveTicket(
          Ticket(
            id: 't-mega',
            gameType: LotteryGameType.megaSena,
            startContest: 2850,
            games: [
              TicketGame(
                id: 'g-mega',
                gameType: LotteryGameType.megaSena,
                numbers: const [1, 2, 3, 4, 50, 51],
              ),
            ],
            amountPaid: 6.0,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await ticketRepository.saveTicket(
          Ticket(
            id: 't-loto',
            gameType: LotteryGameType.lotofacil,
            startContest: 3300,
            games: [
              TicketGame(
                id: 'g-loto',
                gameType: LotteryGameType.lotofacil,
                numbers: List<int>.generate(15, (i) => i + 1),
              ),
            ],
            amountPaid: 3.5,
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

        await vm.syncAllLatest();
        await _pumpEventQueue();

        expect(vm.errorMessage, isNull);
        expect(vm.latestDrawsByGameType.keys, containsAll(LotteryGameType.values));
        expect(vm.latestDraw?.gameType, LotteryGameType.megaSena);
        expect(vm.latestDraw?.contestNumber, 2850);

        expect(vm.latestContestResults, hasLength(2));
        final byTicketId = {
          for (final r in vm.latestContestResults) r.ticket.id: r,
        };
        expect(byTicketId['t-mega']!.drawResult.gameType, LotteryGameType.megaSena);
        expect(byTicketId['t-mega']!.totalQuadras, 1);
        expect(byTicketId['t-loto']!.drawResult.gameType, LotteryGameType.lotofacil);
        expect(byTicketId['t-loto']!.totalCountsByHit[15], 1);

        vm.setActiveGameType(LotteryGameType.duplaSena);
        expect(vm.latestDraw?.gameType, LotteryGameType.duplaSena);
        expect(vm.latestDraw?.contestNumber, 2800);
        expect(vm.suggestedNextContest, 2801);
      },
    );

    test(
      'syncLatestFor, simulateNumbers e saveManualProvisional suportam Dupla Sena e Lotofácil',
      () async {
        final vm = DashboardViewModel(
          drawRepository: drawRepository,
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);

        await vm.syncLatestFor(LotteryGameType.quina);
        await _pumpEventQueue();
        expect(vm.latestDrawsByGameType[LotteryGameType.quina]?.contestNumber, 6600);

        await ticketRepository.saveTicket(
          Ticket(
            id: 't-dupla',
            gameType: LotteryGameType.duplaSena,
            startContest: 2805,
            games: [
              TicketGame(
                id: 'g-dupla',
                gameType: LotteryGameType.duplaSena,
                numbers: const [2, 12, 22, 32, 42, 48],
              ),
            ],
            amountPaid: 3.0,
            createdAt: DateTime.utc(2026, 1, 3),
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'f-dupla',
            gameType: LotteryGameType.duplaSena,
            name: 'Dupla Fixa',
            numbers: const [1, 10, 20, 30, 40, 50],
            createdAt: DateTime.utc(2026, 1, 3),
          ),
        );
        await _pumpEventQueue();

        final sim = vm.simulateNumbers(
          const [1, 10, 20, 30, 40, 50],
          gameType: LotteryGameType.duplaSena,
          secondaryNumbers: const [2, 12, 22, 32, 42, 48],
        );
        expect(sim.tickets, hasLength(1));
        expect(sim.tickets.first.totalSenas, 1);
        expect(sim.favorites, hasLength(1));
        expect(sim.favorites.first.prizeBreakdown.senaCount, 1);

        await vm.saveManualProvisional(
          contestNumber: 3305,
          gameType: LotteryGameType.lotofacil,
          numbers: List<int>.generate(15, (i) => i + 1),
          prizeTiers: const [
            PrizeTierResult(
              tier: 1,
              hitCount: 15,
              label: '15 acertos',
              prize: 900000.0,
            ),
          ],
        );
        await _pumpEventQueue();

        final savedLoto = vm.latestDrawsByGameType[LotteryGameType.lotofacil];
        expect(savedLoto, isNotNull);
        expect(savedLoto!.contestNumber, 3305);
        expect(savedLoto.isProvisionalManual, isTrue);
        expect(savedLoto.effectivePrizeTiers.first.prize, 900000.0);
      },
    );

    test(
      'syncAllLatest trata falha parcial sem sobrescrever sorteio manual mais novo salvo durante o sync',
      () async {
        final quinaGate = Completer<void>();
        final partialApi = _MultiLotteryFakeApiService(
          onFetchLatest: (gameType) async {
            if (gameType == LotteryGameType.megaSena) {
              return DrawResult(
                contestNumber: 2850,
                numbers: const [1, 2, 3, 4, 5, 6],
                source: DrawSource.api,
                gameType: LotteryGameType.megaSena,
              );
            }
            if (gameType == LotteryGameType.lotofacil) {
              throw LotteryApiException(
                message: 'Falha simulada Lotofácil',
                errorsByProvider: const {},
              );
            }
            if (gameType == LotteryGameType.quina) {
              await quinaGate.future;
              return DrawResult(
                contestNumber: 6600,
                numbers: const [5, 10, 15, 20, 25],
                source: DrawSource.api,
                gameType: LotteryGameType.quina,
              );
            }
            if (gameType == LotteryGameType.lotomania) {
              return DrawResult(
                contestNumber: 2700,
                numbers: _lotomania20(),
                source: DrawSource.api,
                gameType: LotteryGameType.lotomania,
              );
            }
            return DrawResult(
              contestNumber: 2800,
              numbers: const [1, 10, 20, 30, 40, 50],
              secondaryNumbers: const [2, 12, 22, 32, 42, 48],
              source: DrawSource.api,
              gameType: LotteryGameType.duplaSena,
            );
          },
        );
        final customRepo = DrawRepository(db: db, apiService: partialApi);
        addTearDown(customRepo.dispose);

        final vm = DashboardViewModel(
          drawRepository: customRepo,
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);

        final syncFuture = vm.syncAllLatest();
        await _pumpEventQueue();

        // Enquanto Quina ainda está pendente, um sorteio manual mais novo (2855) entra via stream
        await customRepo.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2855,
            gameType: LotteryGameType.megaSena,
            numbers: const [10, 20, 30, 40, 50, 60],
          ),
        );
        await _pumpEventQueue();

        quinaGate.complete();
        await syncFuture;

        expect(vm.isSyncing, isFalse);
        expect(vm.errorMessage, contains('Lotofácil'));
        expect(vm.latestDrawsByGameType[LotteryGameType.megaSena]?.contestNumber, 2855);
        expect(vm.latestDrawsByGameType[LotteryGameType.quina]?.contestNumber, 6600);
        expect(vm.latestDrawsByGameType[LotteryGameType.lotofacil], isNull);
        expect(vm.latestDrawsByGameType[LotteryGameType.lotomania]?.contestNumber, 2700);
        expect(vm.latestDrawsByGameType[LotteryGameType.duplaSena]?.contestNumber, 2800);
      },
    );

    test(
      'latestContestResults e simulateNumbers isolam modalidades mesmo com colisão de número de concurso',
      () async {
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 500,
            gameType: LotteryGameType.megaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
            source: DrawSource.manual,
          ),
        );
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 500,
            gameType: LotteryGameType.quina,
            numbers: const [10, 20, 30, 40, 50],
            source: DrawSource.manual,
          ),
        );

        await ticketRepository.saveTicket(
          Ticket(
            id: 'col-mega',
            gameType: LotteryGameType.megaSena,
            startContest: 500,
            games: [
              TicketGame(
                id: 'g-m',
                gameType: LotteryGameType.megaSena,
                numbers: const [1, 2, 3, 4, 5, 6],
              ),
            ],
            amountPaid: 6.0,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await ticketRepository.saveTicket(
          Ticket(
            id: 'col-quina',
            gameType: LotteryGameType.quina,
            startContest: 500,
            games: [
              TicketGame(
                id: 'g-q',
                gameType: LotteryGameType.quina,
                numbers: const [10, 20, 30, 40, 50],
              ),
            ],
            amountPaid: 3.0,
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'fav-m',
            gameType: LotteryGameType.megaSena,
            name: 'Fav Mega',
            numbers: const [1, 2, 3, 4, 5, 6],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'fav-q',
            gameType: LotteryGameType.quina,
            name: 'Fav Quina',
            numbers: const [10, 20, 30, 40, 50],
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

        final vm = DashboardViewModel(
          drawRepository: drawRepository,
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(vm.latestContestResults, hasLength(2));
        final byId = {for (final r in vm.latestContestResults) r.ticket.id: r};
        expect(byId['col-mega']!.drawResult.gameType, LotteryGameType.megaSena);
        expect(byId['col-mega']!.totalSenas, 1);
        expect(byId['col-quina']!.drawResult.gameType, LotteryGameType.quina);
        expect(byId['col-quina']!.totalCountsByHit[5], 1);

        // Simulação na Mega-Sena não deve incluir bilhetes nem favoritos da Quina
        final megaSim = vm.simulateNumbers(
          const [1, 2, 3, 4, 5, 6],
          gameType: LotteryGameType.megaSena,
        );
        expect(megaSim.tickets.map((t) => t.ticket.id), ['col-mega']);
        expect(megaSim.favorites.map((f) => f.game.id), ['fav-m']);

        // Simulação na Quina não deve incluir bilhetes nem favoritos da Mega-Sena
        final quinaSim = vm.simulateNumbers(
          const [10, 20, 30, 40, 50],
          gameType: LotteryGameType.quina,
        );
        expect(quinaSim.tickets.map((t) => t.ticket.id), ['col-quina']);
        expect(quinaSim.favorites.map((f) => f.game.id), ['fav-q']);
      },
    );
  });

  group('TicketsViewModel multi-loteria', () {
    test(
      'evita colisão de concurso entre modalidades via drawsByKey e calcula custos/parsing por modalidade',
      () async {
        // Mesmo número de concurso (100) em duas modalidades diferentes
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 100,
            gameType: LotteryGameType.megaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
            source: DrawSource.manual,
            quadraPrize: 1000.0,
          ),
        );
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 100,
            gameType: LotteryGameType.quina,
            numbers: const [10, 20, 30, 40, 50],
            source: DrawSource.manual,
            prizeTiers: const [
              PrizeTierResult(
                tier: 1,
                hitCount: 5,
                label: 'Quina',
                prize: 250000.0,
              ),
            ],
          ),
        );

        await ticketRepository.saveTicket(
          Ticket(
            id: 't-mega-100',
            gameType: LotteryGameType.megaSena,
            startContest: 100,
            games: [
              TicketGame(
                id: 'g-m',
                gameType: LotteryGameType.megaSena,
                numbers: const [1, 2, 3, 4, 50, 51],
              ),
            ],
            amountPaid: 6.0,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await ticketRepository.saveTicket(
          Ticket(
            id: 't-quina-100',
            gameType: LotteryGameType.quina,
            startContest: 100,
            games: [
              TicketGame(
                id: 'g-q',
                gameType: LotteryGameType.quina,
                numbers: const [10, 20, 30, 40, 50],
              ),
            ],
            amountPaid: 3.0,
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

        await settingsRepository.setSimpleBetPriceFor(
          LotteryGameType.lotofacil,
          4.0,
        );

        final vm = TicketsViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(vm.activeGameTypeFilter, isNull);
        expect(vm.filteredTickets, hasLength(2));
        expect(vm.drawsByKey[(LotteryGameType.megaSena, 100)]?.numbers, [1, 2, 3, 4, 5, 6]);
        expect(vm.drawsByKey[(LotteryGameType.quina, 100)]?.numbers, [10, 20, 30, 40, 50]);
        expect(vm.simpleBetPriceFor(LotteryGameType.lotofacil), 4.0);
        expect(vm.suggestedNextContestFor(LotteryGameType.quina), 101);
        expect(vm.suggestedNextContestFor(LotteryGameType.lotofacil), 1);

        final megaCheck = vm.checkTicketForContests(
          vm.findTicketById('t-mega-100')!,
        );
        expect(megaCheck.single.checkResult?.totalQuadras, 1);

        final quinaCheck = vm.checkTicketForContests(
          vm.findTicketById('t-quina-100')!,
        );
        expect(quinaCheck.single.checkResult?.totalCountsByHit[5], 1);
        expect(quinaCheck.single.checkResult?.grossPrize, 250000.0);

        vm.setGameTypeFilter(LotteryGameType.quina);
        expect(vm.filteredTickets.map((t) => t.id), ['t-quina-100']);
        expect(vm.drawsByContest[100]?.gameType, LotteryGameType.quina);

        // Lotofácil: 16 dezenas = C(16,15)=16 apostas * R$ 4,00 = R$ 64,00
        expect(
          vm.calculateTheoreticalCost(
            [16],
            1,
            gameType: LotteryGameType.lotofacil,
          ),
          64.0,
        );

        final parsedLotomania = vm.parseBulkGames(
          _lotomania50().map((n) => n.toString().padLeft(2, '0')).join(' '),
          gameType: LotteryGameType.lotomania,
        );
        expect(parsedLotomania.hasErrors, isFalse);
        expect(parsedLotomania.validGames.single.gameType, LotteryGameType.lotomania);
      },
    );
  });

  group('FavoritesViewModel multi-loteria', () {
    test(
      'filtra por modalidade, usa preço e último sorteio corretos por modalidade',
      () async {
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 3300,
            gameType: LotteryGameType.lotofacil,
            numbers: List<int>.generate(15, (i) => i + 1),
            source: DrawSource.api,
            nextContestNumber: 3305,
          ),
        );
        await settingsRepository.setSimpleBetPriceFor(
          LotteryGameType.lotofacil,
          4.0,
        );

        final megaFav = FavoriteGame(
          id: 'fav-mega',
          gameType: LotteryGameType.megaSena,
          name: 'Mega Fixo',
          numbers: const [1, 2, 3, 4, 5, 6],
          createdAt: DateTime.utc(2026, 1, 1),
        );
        final lotoFav = FavoriteGame(
          id: 'fav-loto',
          gameType: LotteryGameType.lotofacil,
          name: 'Lotofácil 16',
          numbers: List<int>.generate(16, (i) => i + 1),
          createdAt: DateTime.utc(2026, 1, 2),
        );
        await favoriteRepository.saveFavorite(megaFav);
        await favoriteRepository.saveFavorite(lotoFav);

        final vm = FavoritesViewModel(
          favoriteRepository: favoriteRepository,
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(vm.activeGameTypeFilter, isNull);
        expect(vm.favorites, hasLength(2));
        expect(vm.simpleBetPrices[LotteryGameType.lotofacil], 4.0);
        expect(vm.calculateCost(lotoFav, contestCount: 2), 128.0);

        final check = vm.checkAgainstLatest(lotoFav);
        expect(check, isNotNull);
        expect(check!.hitCount, 15);
        expect(check.prizeBreakdown.countsByHit[15], 1);

        final ticket = await vm.betFavoriteOnNextContest(lotoFav);
        expect(ticket.gameType, LotteryGameType.lotofacil);
        expect(ticket.startContest, 3305);
        expect(ticket.amountPaid, 64.0);

        vm.setGameTypeFilter(LotteryGameType.lotofacil);
        expect(vm.favorites.map((f) => f.id), ['fav-loto']);
        expect(vm.latestDraw?.contestNumber, 3300);
      },
    );
  });

  group('DrawsViewModel multi-loteria', () {
    test(
      'filtra por selectedGameType, expõe supportsCompactHistory e repassa gameType nas operações',
      () async {
        final vm = DrawsViewModel(drawRepository: drawRepository);
        addTearDown(vm.dispose);

        expect(vm.selectedGameType, LotteryGameType.megaSena);
        expect(vm.supportsCompactHistory, isTrue);

        await vm.syncLatest();
        await _pumpEventQueue();
        expect(vm.draws, hasLength(1));
        expect(vm.draws.single.contestNumber, 2850);

        vm.setSelectedGameType(LotteryGameType.quina);
        expect(vm.selectedGameType, LotteryGameType.quina);
        expect(vm.supportsCompactHistory, isFalse);
        expect(vm.draws, isEmpty);

        await vm.syncContest(6500);
        await _pumpEventQueue();
        expect(vm.draws, hasLength(1));
        expect(vm.draws.single.contestNumber, 6500);
        expect(vm.suggestedNextContest, 6501);

        final manualQuina = DrawResult.manualProvisional(
          contestNumber: 6501,
          gameType: LotteryGameType.quina,
          numbers: const [1, 10, 20, 30, 40],
        );
        await vm.saveManualDraw(manualQuina);
        await _pumpEventQueue();
        expect(vm.draws, hasLength(2));

        final deleted = await vm.deleteManualDraw(6501);
        await _pumpEventQueue();
        expect(deleted, isTrue);
        expect(vm.draws, hasLength(1));

        expect(
          fakeApi.calls,
          containsAll([
            ('fetchLatest', LotteryGameType.megaSena, null),
            ('fetchByContest', LotteryGameType.quina, 6500),
          ]),
        );
      },
    );

    test(
      'deleteManualDraw isola por modalidade sem colisão de concurso e setSelectedGameType limpa mensagens',
      () async {
        await drawRepository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 777,
            gameType: LotteryGameType.megaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
          ),
        );
        await drawRepository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 777,
            gameType: LotteryGameType.quina,
            numbers: const [1, 10, 20, 30, 40],
          ),
        );

        final vm = DrawsViewModel(drawRepository: drawRepository);
        addTearDown(vm.dispose);
        await _pumpEventQueue();

        // Gera mensagem em Mega-Sena
        await vm.syncLatest();
        expect(vm.statusMessage, isNotNull);
        expect(vm.lastSyncOutcome, isNotNull);

        // Trocar para Quina deve limpar mensagens e outcome anterior
        vm.setSelectedGameType(LotteryGameType.quina);
        expect(vm.statusMessage, isNull);
        expect(vm.errorMessage, isNull);
        expect(vm.lastSyncOutcome, isNull);

        // Excluir #777 na Quina deve preservar #777 na Mega-Sena
        final deleted = await vm.deleteManualDraw(777);
        await _pumpEventQueue();
        expect(deleted, isTrue);
        expect(vm.draws, isEmpty);

        vm.setSelectedGameType(LotteryGameType.megaSena);
        expect(vm.draws.map((d) => d.contestNumber), [2850, 777]);

        // Mensagem clara quando modalidade não suporta histórico compacto automático
        vm.setSelectedGameType(LotteryGameType.quina);
        final added = await vm.syncFullCompactHistory();
        expect(added, 0);
        expect(
          vm.statusMessage,
          contains('Histórico compacto automático ainda não está disponível para Quina'),
        );
      },
    );
  });

  group('HistoryCheckViewModel multi-loteria', () {
    test(
      'alterna selectedGameType, filtra favoritos/histórico e valida faixas específicas (ex.: Lotomania 0..99, 50 dezenas)',
      () async {
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 2700,
            gameType: LotteryGameType.lotomania,
            numbers: _lotomania20(),
            source: DrawSource.api,
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'fav-mega',
            gameType: LotteryGameType.megaSena,
            name: 'Mega',
            numbers: const [1, 2, 3, 4, 5, 6],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'fav-lotomania',
            gameType: LotteryGameType.lotomania,
            name: 'Lotomania 50',
            numbers: _lotomania50(),
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

        final vm = HistoryCheckViewModel(
          drawRepository: drawRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(vm.selectedGameType, LotteryGameType.megaSena);
        expect(vm.historyCount, 0);
        expect(vm.favorites.map((f) => f.id), ['fav-mega']);

        vm.setSelectedGameType(LotteryGameType.lotomania);
        expect(vm.historyCount, 1);
        expect(vm.favorites.map((f) => f.id), ['fav-lotomania']);
        expect(vm.supportsCompactHistory, isFalse);

        vm.setSelectedNumbers(_lotomania50());
        expect(vm.selectedNumbers.contains(0), isTrue);
        expect(vm.canCheck, isTrue);

        await vm.runCheck();
        expect(vm.report, isNotNull);
        expect(vm.report!.gameType, LotteryGameType.lotomania);
        expect(vm.report!.totalDrawsChecked, 1);
        expect(vm.report!.bestHitCount, 20);
        expect(vm.report!.prizesByHitCount[20], 1);
      },
    );

    test(
      'loadFavorite alterna modalidade limpando report, valida Lotomania com 49 dezenas, repassa gameType em fetchContestPrizeDetails e protege troca durante await',
      () async {
        final fetchGate = Completer<void>();
        final controlledApi = _MultiLotteryFakeApiService(
          onFetchByContest: (contestNumber, gameType) async {
            if (!fetchGate.isCompleted) {
              await fetchGate.future;
            }
            return DrawResult(
              contestNumber: contestNumber,
              gameType: gameType,
              numbers: const [1, 2, 3, 4, 5],
              source: DrawSource.api,
              prizeTiers: const [
                PrizeTierResult(
                  tier: 1,
                  hitCount: 5,
                  label: 'Quina',
                  prize: 100000.0,
                ),
              ],
            );
          },
        );
        final customRepo = DrawRepository(db: db, apiService: controlledApi);
        addTearDown(customRepo.dispose);

        await customRepo.saveManualDraw(
          DrawResult(
            contestNumber: 10,
            gameType: LotteryGameType.megaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
            source: DrawSource.api,
          ),
        );

        final vm = HistoryCheckViewModel(
          drawRepository: customRepo,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(vm.dispose);
        await _pumpEventQueue();

        // Gera report na Mega-Sena
        vm.setSelectedNumbers(const [1, 2, 3, 4, 5, 6]);
        await vm.runCheck();
        expect(vm.report, isNotNull);
        expect(vm.report!.gameType, LotteryGameType.megaSena);

        // loadFavorite de outra modalidade deve alternar selectedGameType e limpar report anterior
        vm.loadFavorite(
          FavoriteGame(
            id: 'fav-quina',
            gameType: LotteryGameType.quina,
            name: 'Quina Fixa',
            numbers: const [1, 2, 3, 4, 5],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        expect(vm.selectedGameType, LotteryGameType.quina);
        expect(vm.report, isNull);
        expect(vm.selectedNumbers, {1, 2, 3, 4, 5});

        // Validação de Lotomania com 49 dezenas (precisa exatamente 50)
        vm.setSelectedGameType(LotteryGameType.lotomania);
        vm.setSelectedNumbers(List<int>.generate(49, (i) => i));
        expect(vm.canCheck, isFalse);
        await vm.runCheck();
        expect(vm.errorMessage, contains('exatamente 50'));
        expect(vm.report, isNull);

        // Volta para Quina e testa fetchContestPrizeDetails passando gameType: quina
        vm.setSelectedGameType(LotteryGameType.quina);
        vm.setSelectedNumbers(const [1, 2, 3, 4, 5]);
        fetchGate.complete();
        await vm.fetchContestPrizeDetails(6500);

        expect(
          controlledApi.calls,
          contains(('fetchByContest', LotteryGameType.quina, 6500)),
        );
        expect(vm.report, isNotNull);
        expect(vm.report!.gameType, LotteryGameType.quina);
        expect(
          vm.report!.winningMatches.single.prizeBreakdown.grossPrize,
          100000.0,
        );

        // Proteção contra troca de modalidade durante await de fetchContestPrizeDetails
        final slowGate = Completer<void>();
        final slowApi = _MultiLotteryFakeApiService(
          onFetchByContest: (contestNumber, gameType) async {
            await slowGate.future;
            return DrawResult(
              contestNumber: contestNumber,
              gameType: gameType,
              numbers: const [1, 2, 3, 4, 5],
              source: DrawSource.api,
            );
          },
        );
        final slowRepo = DrawRepository(db: db, apiService: slowApi);
        addTearDown(slowRepo.dispose);

        final raceVm = HistoryCheckViewModel(
          drawRepository: slowRepo,
          favoriteGameRepository: favoriteRepository,
          initialGameType: LotteryGameType.quina,
        );
        addTearDown(raceVm.dispose);
        await _pumpEventQueue();

        raceVm.setSelectedNumbers(const [1, 2, 3, 4, 5]);
        final pendingFetch = raceVm.fetchContestPrizeDetails(6501);
        expect(raceVm.loadingContestNumber, 6501);

        // Usuário troca para Lotofácil antes da resposta da Quina chegar
        raceVm.setSelectedGameType(LotteryGameType.lotofacil);
        slowGate.complete();
        await pendingFetch;

        expect(raceVm.loadingContestNumber, isNull);
        expect(raceVm.selectedGameType, LotteryGameType.lotofacil);
        expect(raceVm.report, isNull);
        expect(raceVm.statusMessage, isNull);
      },
    );
  });

  group('FinanceViewModel multi-loteria', () {
    test(
      'consolida múltiplas modalidades sem colisão de concurso e expõe summaryByGameType + gameTypeFilter',
      () async {
        // Concurso 10 em Mega-Sena e Lotofácil com dezenas diferentes
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 10,
            gameType: LotteryGameType.megaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
            source: DrawSource.manual,
            quadraPrize: 1000.0,
          ),
        );
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 10,
            gameType: LotteryGameType.lotofacil,
            numbers: List<int>.generate(15, (i) => i + 1),
            source: DrawSource.manual,
            prizeTiers: const [
              PrizeTierResult(
                tier: 1,
                hitCount: 15,
                label: '15 acertos',
                prize: 500000.0,
              ),
            ],
          ),
        );

        await ticketRepository.saveTicket(
          Ticket(
            id: 'fin-mega',
            gameType: LotteryGameType.megaSena,
            startContest: 10,
            games: [
              TicketGame(
                id: 'g-m',
                gameType: LotteryGameType.megaSena,
                numbers: const [1, 2, 3, 4, 50, 51],
              ),
            ],
            amountPaid: 6.0,
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );
        await ticketRepository.saveTicket(
          Ticket(
            id: 'fin-loto',
            gameType: LotteryGameType.lotofacil,
            startContest: 10,
            games: [
              TicketGame(
                id: 'g-l',
                gameType: LotteryGameType.lotofacil,
                numbers: List<int>.generate(15, (i) => i + 1),
              ),
            ],
            amountPaid: 3.5,
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );

        final vm = FinanceViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(vm.gameTypeFilter, isNull);
        expect(vm.summary.totalTickets, 2);
        expect(vm.summary.totalSpent, 9.5);
        expect(vm.summary.totalWon, 501000.0);
        expect(vm.summaryByGameType.keys, containsAll([
          LotteryGameType.megaSena,
          LotteryGameType.lotofacil,
        ]));
        expect(vm.summaryByGameType[LotteryGameType.megaSena]!.totalWon, 1000.0);
        expect(vm.summaryByGameType[LotteryGameType.lotofacil]!.totalWon, 500000.0);

        vm.setGameTypeFilter(LotteryGameType.lotofacil);
        expect(vm.summary.totalTickets, 1);
        expect(vm.summary.totalSpent, 3.5);
        expect(vm.summary.totalWon, 500000.0);
        expect(vm.summaryByGameType.keys, [LotteryGameType.lotofacil]);
      },
    );
  });

  group('SettingsViewModel multi-loteria', () {
    test(
      'observa e atualiza preços por modalidade e restaura padrões com resetAllSimpleBetPrices',
      () async {
        final vm = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        expect(
          vm.simpleBetPriceFor(LotteryGameType.lotofacil),
          LotteryGameType.lotofacil.spec.defaultSimpleBetPrice,
        );
        expect(vm.simpleBetPrices, hasLength(LotteryGameType.values.length));

        await vm.updateSimpleBetPriceFor(LotteryGameType.lotofacil, 4.25);
        expect(vm.simpleBetPriceFor(LotteryGameType.lotofacil), 4.25);
        expect(
          await settingsRepository.getSimpleBetPriceFor(
            LotteryGameType.lotofacil,
          ),
          4.25,
        );

        await vm.updateSimpleBetPriceFor(LotteryGameType.quina, -2.0);
        expect(vm.errorMessage, isNotNull);
        expect(
          vm.simpleBetPriceFor(LotteryGameType.quina),
          LotteryGameType.quina.spec.defaultSimpleBetPrice,
        );

        await vm.resetAllSimpleBetPrices();
        expect(vm.errorMessage, isNull);
        expect(
          vm.simpleBetPriceFor(LotteryGameType.lotofacil),
          LotteryGameType.lotofacil.spec.defaultSimpleBetPrice,
        );
        expect(
          vm.simpleBetPrice,
          LotteryGameType.megaSena.spec.defaultSimpleBetPrice,
        );
      },
    );

    test(
      'updateSimpleBetPrice legado reflete em simpleBetPrices[megaSena] e erro de repositório popula errorMessage',
      () async {
        final vm = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(vm.dispose);

        await _pumpEventQueue();

        await vm.updateSimpleBetPrice(7.75);
        expect(vm.simpleBetPrice, 7.75);
        expect(vm.simpleBetPrices[LotteryGameType.megaSena], 7.75);
        expect(vm.simpleBetPriceFor(LotteryGameType.megaSena), 7.75);

        final allPricesController =
            StreamController<Map<LotteryGameType, double>>();
        addTearDown(allPricesController.close);

        final failingRepo = _FailingSettingsRepository(
          db,
          allPricesStream: allPricesController.stream,
          throwOnSetPriceFor: true,
        );
        final failingVm = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: failingRepo,
        );
        addTearDown(failingVm.dispose);

        allPricesController.addError(Exception('falha stream preços'));
        await _pumpEventQueue();
        expect(
          failingVm.errorMessage,
          contains('Erro ao carregar valores das apostas:'),
        );

        await failingVm.updateSimpleBetPriceFor(LotteryGameType.lotofacil, 5.0);
        expect(
          failingVm.errorMessage,
          contains('Erro ao atualizar valor da aposta:'),
        );
        expect(
          failingVm.simpleBetPriceFor(LotteryGameType.lotofacil),
          LotteryGameType.lotofacil.spec.defaultSimpleBetPrice,
        );
      },
    );

    test(
      'watchAllSimpleBetPrices com valor customizado na emissão inicial não é sobrescrito pelo default do stream legado',
      () async {
        final allPricesController =
            StreamController<Map<LotteryGameType, double>>();
        addTearDown(allPricesController.close);

        final customRepo = _FailingSettingsRepository(
          db,
          allPricesStream: allPricesController.stream,
        );
        final vm = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: customRepo,
        );
        addTearDown(vm.dispose);

        // Permite que super.watchSimpleBetPrice() emita o valor default (6.0) do banco vazio
        await _pumpEventQueue();
        expect(vm.simpleBetPrice, 6.0);

        // Primeira emissão de watchAllSimpleBetPrices com valor customizado (9.0)
        allPricesController.add({
          for (final gameType in LotteryGameType.values)
            gameType: gameType == LotteryGameType.megaSena
                ? 9.0
                : gameType.spec.defaultSimpleBetPrice,
        });
        await _pumpEventQueue();

        expect(vm.simpleBetPrice, 9.0);
        expect(vm.simpleBetPriceFor(LotteryGameType.megaSena), 9.0);
      },
    );
  });
}
