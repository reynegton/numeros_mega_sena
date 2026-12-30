import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/features/finance/view_models/finance_view_model.dart';

class _FakeLotteryApiService extends LotteryApiService {
  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => throw UnimplementedError();

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => throw UnimplementedError();

  @override
  Future<List<DrawResult>> fetchFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => const [];
}

class _FailingTicketRepository extends TicketRepository {
  _FailingTicketRepository(super.db, this._controller);

  final StreamController<List<Ticket>> _controller;

  @override
  Stream<List<Ticket>> watchAllTickets() => _controller.stream;
}

class _FailingDrawRepository extends DrawRepository {
  _FailingDrawRepository({
    required super.db,
    required super.apiService,
    required this.controller,
  });

  final StreamController<List<DrawResult>> controller;

  @override
  Stream<List<DrawResult>> watchAllDraws() => controller.stream;
}

Future<void> _pumpEventQueue() => Future<void>.delayed(Duration.zero);

void main() {
  late AppDatabase db;
  late DrawRepository drawRepository;
  late TicketRepository ticketRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    drawRepository = DrawRepository(
      db: db,
      apiService: _FakeLotteryApiService(),
    );
    ticketRepository = TicketRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('FinanceViewModel', () {
    test(
      'calcula balanço reativamente e atualiza quando tickets e draws mudam',
      () async {
        final viewModel = FinanceViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
        );
        addTearDown(viewModel.dispose);

        await _pumpEventQueue();
        expect(viewModel.filter, TicketModalityFilter.all);
        expect(viewModel.summary.totalTickets, 0);
        expect(viewModel.summary.totalSpent, 0);
        expect(viewModel.summary.totalWon, 0);
        expect(viewModel.errorMessage, isNull);

        await ticketRepository.saveTicket(
          Ticket(
            id: 't-1',
            title: 'Bilhete 1',
            startContest: 300,
            contestCount: 1,
            games: [
              TicketGame(id: 'g-1', numbers: const [1, 2, 3, 4, 50, 51]),
            ],
            amountPaid: 6.0,
            createdAt: DateTime(2025, 3, 1),
          ),
        );
        await _pumpEventQueue();

        expect(viewModel.summary.totalTickets, 1);
        expect(viewModel.summary.totalSpent, 6.0);
        expect(viewModel.summary.totalWon, 0.0);
        expect(viewModel.summary.pendingContestsCount, 1);
        expect(viewModel.summary.checkedContestsCount, 0);

        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 300,
            numbers: const [1, 2, 3, 4, 5, 6],
            source: DrawSource.manual,
            quadraPrize: 1000.0,
            quinaPrize: 10000.0,
            senaPrize: 100000.0,
          ),
        );
        await _pumpEventQueue();

        expect(viewModel.summary.checkedContestsCount, 1);
        expect(viewModel.summary.pendingContestsCount, 0);
        expect(viewModel.summary.totalQuadras, 1);
        expect(viewModel.summary.totalWon, 1000.0);
        expect(viewModel.summary.netBalance, 994.0);

        await ticketRepository.deleteTicket('t-1');
        await _pumpEventQueue();

        expect(viewModel.summary.totalTickets, 0);
        expect(viewModel.summary.totalSpent, 0.0);
        expect(viewModel.summary.totalWon, 0.0);
      },
    );

    test('aplica filtros all, single, teimosinha e bolao', () async {
      await drawRepository.saveManualDraw(
        DrawResult(
          contestNumber: 300,
          numbers: const [1, 2, 3, 4, 5, 6],
          source: DrawSource.manual,
          quadraPrize: 1000.0,
          quinaPrize: 10000.0,
          senaPrize: 100000.0,
        ),
      );
      await drawRepository.saveManualDraw(
        DrawResult.manualProvisional(
          contestNumber: 301,
          numbers: const [1, 2, 3, 4, 20, 21],
        ),
      );

      await ticketRepository.saveTicket(
        Ticket(
          id: 't-single',
          title: 'Avulso',
          startContest: 300,
          contestCount: 1,
          games: [
            TicketGame(id: 'g-1', numbers: const [1, 2, 3, 4, 50, 51]),
          ],
          amountPaid: 6.0,
          createdAt: DateTime(2025, 3, 1),
        ),
      );
      await ticketRepository.saveTicket(
        Ticket(
          id: 't-teimo',
          title: 'Teimosinha',
          startContest: 300,
          contestCount: 2,
          games: [
            TicketGame(id: 'g-2', numbers: const [1, 2, 3, 4, 40, 41]),
          ],
          amountPaid: 12.0,
          createdAt: DateTime(2025, 3, 2),
        ),
      );
      await ticketRepository.saveTicket(
        Ticket(
          id: 't-bolao',
          title: 'Bolao',
          startContest: 300,
          contestCount: 1,
          isBolao: true,
          totalShares: 10,
          myShares: 2,
          games: [
            TicketGame(id: 'g-3', numbers: const [1, 2, 3, 4, 30, 31]),
          ],
          amountPaid: 20.0,
          createdAt: DateTime(2025, 3, 3),
        ),
      );

      final viewModel = FinanceViewModel(
        ticketRepository: ticketRepository,
        drawRepository: drawRepository,
      );
      addTearDown(viewModel.dispose);

      await _pumpEventQueue();

      var notifications = 0;
      viewModel.addListener(() => notifications++);

      expect(viewModel.filter, TicketModalityFilter.all);
      expect(viewModel.summary.totalTickets, 3);
      expect(viewModel.summary.totalSpent, 38.0);
      expect(viewModel.summary.totalWon, 2200.0);
      expect(viewModel.summary.pendingPrizeConfirmations, 1);

      // Definir o mesmo filtro não notifica.
      viewModel.setFilter(TicketModalityFilter.all);
      expect(notifications, 0);

      viewModel.setFilter(TicketModalityFilter.single);
      expect(notifications, 1);
      expect(viewModel.summary.totalTickets, 1);
      expect(viewModel.summary.totalSpent, 6.0);
      expect(viewModel.summary.totalWon, 1000.0);
      expect(viewModel.summary.pendingPrizeConfirmations, 0);

      viewModel.setFilter(TicketModalityFilter.teimosinha);
      expect(notifications, 2);
      expect(viewModel.summary.totalTickets, 1);
      expect(viewModel.summary.totalSpent, 12.0);
      expect(viewModel.summary.totalWon, 1000.0);
      expect(viewModel.summary.pendingPrizeConfirmations, 1);

      viewModel.setFilter(TicketModalityFilter.bolao);
      expect(notifications, 3);
      expect(viewModel.summary.totalTickets, 1);
      expect(viewModel.summary.totalSpent, 20.0);
      expect(viewModel.summary.totalWon, 200.0);
      expect(viewModel.summary.pendingPrizeConfirmations, 0);

      viewModel.setFilter(TicketModalityFilter.all);
      expect(notifications, 4);
      expect(viewModel.summary.totalTickets, 3);
    });

    test('captura erros dos streams e permite limpar com clearError', () async {
      final ticketController = StreamController<List<Ticket>>();
      final drawController = StreamController<List<DrawResult>>();
      addTearDown(() async {
        await ticketController.close();
        await drawController.close();
      });

      final viewModel = FinanceViewModel(
        ticketRepository: _FailingTicketRepository(db, ticketController),
        drawRepository: _FailingDrawRepository(
          db: db,
          apiService: _FakeLotteryApiService(),
          controller: drawController,
        ),
      );
      addTearDown(viewModel.dispose);

      ticketController.addError(Exception('falha tickets'));
      await _pumpEventQueue();
      expect(viewModel.errorMessage, contains('Erro ao carregar bilhetes'));

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);

      drawController.addError(Exception('falha draws'));
      await _pumpEventQueue();
      expect(viewModel.errorMessage, contains('Erro ao carregar resultados'));

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });

    test('dispose cancela assinaturas e evita notificações após descarte', () async {
      final ticketController = StreamController<List<Ticket>>();
      final drawController = StreamController<List<DrawResult>>();
      addTearDown(() async {
        await ticketController.close();
        await drawController.close();
      });

      final viewModel = FinanceViewModel(
        ticketRepository: _FailingTicketRepository(db, ticketController),
        drawRepository: _FailingDrawRepository(
          db: db,
          apiService: _FakeLotteryApiService(),
          controller: drawController,
        ),
      );

      var notifications = 0;
      viewModel.addListener(() => notifications++);

      expect(ticketController.hasListener, isTrue);
      expect(drawController.hasListener, isTrue);

      ticketController.add(const []);
      drawController.add(const []);
      await _pumpEventQueue();
      final countBeforeDispose = notifications;

      viewModel.dispose();

      expect(ticketController.hasListener, isFalse);
      expect(drawController.hasListener, isFalse);

      ticketController.add([
        Ticket(
          id: 't-after-dispose',
          title: 'Após dispose',
          startContest: 300,
          contestCount: 1,
          games: [
            TicketGame(id: 'g-1', numbers: const [1, 2, 3, 4, 5, 6]),
          ],
          amountPaid: 6.0,
          createdAt: DateTime(2025, 3, 1),
        ),
      ]);
      drawController.add([
        DrawResult.manualProvisional(
          contestNumber: 300,
          numbers: const [1, 2, 3, 4, 5, 6],
        ),
      ]);
      await _pumpEventQueue();

      expect(notifications, countBeforeDispose);
    });
  });
}
