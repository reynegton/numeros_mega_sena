import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/backup_service.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/features/finance/view_models/finance_settings_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/finance/views/finance_settings_view.dart';
import 'package:mega_sena_conferencia/ui/features/history/view_models/history_check_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/history/views/history_check_view.dart';

class _FakeLotteryApiService extends LotteryApiService {
  _FakeLotteryApiService({
    this.byContest = const {},
    this.compactHistory = const [],
  });

  final Map<int, DrawResult> byContest;
  final List<DrawResult> compactHistory;

  @override
  Future<DrawResult> fetchLatest() async {
    throw UnimplementedError();
  }

  @override
  Future<DrawResult> fetchByContest(int contestNumber) async {
    final draw = byContest[contestNumber];
    if (draw == null) {
      throw LotteryApiException(
        message: 'Concurso $contestNumber não encontrado.',
        errorsByProvider: const {},
      );
    }
    return draw;
  }

  @override
  Future<List<DrawResult>> fetchFullCompactHistory() async {
    return compactHistory;
  }
}

void main() {
  late AppDatabase db;
  late _FakeLotteryApiService fakeApi;
  late DrawRepository drawRepository;
  late TicketRepository ticketRepository;
  late FavoriteGameRepository favoriteRepository;
  late SettingsRepository settingsRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    fakeApi = _FakeLotteryApiService();
    drawRepository = DrawRepository(db: db, apiService: fakeApi);
    ticketRepository = TicketRepository(db);
    favoriteRepository = FavoriteGameRepository(db);
    settingsRepository = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Widget wrapView(Widget child) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    );
  }

  group('HistoryCheckViewModel e HistoryCheckView', () {
    testWidgets(
      'confere jogo premiado com initialNumbers, exibe Sena acumulada e Consultar rateio',
      (tester) async {
        // Concurso 100 sem rateio (compacto) que dá Quadra
        final contest100Compact = DrawResult(
          contestNumber: 100,
          numbers: const [1, 2, 3, 4, 50, 51],
          source: DrawSource.api,
          drawDate: DateTime(2025, 1, 10),
        );
        // Concurso 101 com Sena acumulada (senaWinners: 0, senaPrize: 0)
        final contest101Accumulated = DrawResult(
          contestNumber: 101,
          numbers: const [1, 2, 3, 4, 5, 6],
          source: DrawSource.api,
          drawDate: DateTime(2025, 1, 15),
          accumulated: true,
          senaWinners: 0,
          senaPrize: 0,
          quinaPrize: 45000.0,
          quadraPrize: 900.0,
        );
        final contest100WithPrize = DrawResult(
          contestNumber: 100,
          numbers: const [1, 2, 3, 4, 50, 51],
          source: DrawSource.api,
          drawDate: DateTime(2025, 1, 10),
          accumulated: false,
          senaPrize: 1000000.0,
          quinaPrize: 30000.0,
          quadraPrize: 850.0,
          senaWinners: 1,
          quinaWinners: 20,
          quadraWinners: 1000,
        );

        final api = _FakeLotteryApiService(
          byContest: {100: contest100WithPrize},
          compactHistory: [contest100Compact, contest101Accumulated],
        );
        final customDrawRepo = DrawRepository(db: db, apiService: api);
        await customDrawRepo.syncFullCompactHistory();

        final viewModel = HistoryCheckViewModel(
          drawRepository: customDrawRepo,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(viewModel.dispose);

        await tester.pumpWidget(
          wrapView(
            HistoryCheckView(
              viewModel: viewModel,
              initialNumbers: const [1, 2, 3, 4, 5, 6],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(viewModel.selectedNumbers, {1, 2, 3, 4, 5, 6});
        expect(viewModel.report, isNotNull);
        expect(viewModel.report!.totalDrawsChecked, 2);
        expect(viewModel.report!.totalSenaDraws, 1);
        expect(viewModel.report!.totalQuadraDraws, 1);
        expect(viewModel.report!.bestHitCount, 6);

        expect(find.text('Resumo da conferência'), findsOneWidget);
        expect(find.text('Concurso 101'), findsOneWidget);
        expect(find.text('Concurso 100'), findsOneWidget);
        expect(
          find.textContaining('Sena acumulada neste concurso'),
          findsOneWidget,
        );
        expect(find.text('Consultar rateio'), findsOneWidget);

        // Consulta rateio do concurso 100 e verifica que o botão some após atualizar
        await viewModel.fetchContestPrizeDetails(100);
        await tester.pumpAndSettle();

        expect(find.text('Consultar rateio'), findsNothing);
        expect(find.textContaining('850,00'), findsOneWidget);
      },
    );

    test('carrega favorito e atualiza histórico via syncFullHistory', () async {
      final api = _FakeLotteryApiService(
        compactHistory: [
          DrawResult(
            contestNumber: 200,
            numbers: const [10, 11, 12, 13, 14, 15],
            source: DrawSource.api,
          ),
        ],
      );
      final customDrawRepo = DrawRepository(db: db, apiService: api);
      final viewModel = HistoryCheckViewModel(
        drawRepository: customDrawRepo,
        favoriteGameRepository: favoriteRepository,
      );
      addTearDown(viewModel.dispose);

      final fav = FavoriteGame(
        id: 'fav-1',
        name: 'Meu jogo',
        numbers: const [10, 11, 12, 13, 14, 15],
        createdAt: DateTime(2025, 2, 1),
      );

      viewModel.loadFavorite(fav);
      expect(viewModel.selectedNumbers, {10, 11, 12, 13, 14, 15});

      await viewModel.syncFullHistory();
      expect(viewModel.historyCount, 1);

      await viewModel.runCheck();
      expect(viewModel.report?.totalSenaDraws, 1);
    });
  });

  group('FinanceSettingsViewModel e FinanceSettingsView', () {
    testWidgets(
      'calcula balanço financeiro com filtros e exibe aviso de rateio pendente',
      (tester) async {
        // Concurso 300 oficial com rateio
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
        // Concurso 301 manual SEM rateio (para pendingPrizeConfirmations)
        await drawRepository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 301,
            numbers: const [1, 2, 3, 4, 20, 21],
          ),
        );

        final singleTicket = Ticket(
          id: 't-single',
          title: 'Avulso',
          startContest: 300,
          contestCount: 1,
          games: [
            TicketGame(id: 'g-1', numbers: const [1, 2, 3, 4, 50, 51]),
          ],
          amountPaid: 6.0,
          createdAt: DateTime(2025, 3, 1),
        );

        final teimosinhaTicket = Ticket(
          id: 't-teimo',
          title: 'Teimosinha',
          startContest: 300,
          contestCount: 2,
          games: [
            TicketGame(id: 'g-2', numbers: const [1, 2, 3, 4, 40, 41]),
          ],
          amountPaid: 12.0,
          createdAt: DateTime(2025, 3, 2),
        );

        final bolaoTicket = Ticket(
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
        );

        await ticketRepository.saveTicket(singleTicket);
        await ticketRepository.saveTicket(teimosinhaTicket);
        await ticketRepository.saveTicket(bolaoTicket);

        final viewModel = FinanceSettingsViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
          favoriteGameRepository: favoriteRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        await tester.pumpWidget(
          wrapView(FinanceSettingsView(viewModel: viewModel)),
        );
        await tester.pumpAndSettle();

        // Todos: spent = 6 + 12 + 20 = 38; won = 1000 + 1000 + 200 = 2200; pending = 1
        expect(viewModel.summary.totalTickets, 3);
        expect(viewModel.summary.totalSpent, 38.0);
        expect(viewModel.summary.totalWon, 2200.0);
        expect(viewModel.summary.pendingPrizeConfirmations, 1);

        expect(find.text('Balanço Financeiro'), findsOneWidget);
        expect(
          find.textContaining('aguardando rateio oficial'),
          findsOneWidget,
        );

        // Filtro Avulso
        viewModel.setFilter(TicketModalityFilter.single);
        await tester.pumpAndSettle();
        expect(viewModel.summary.totalTickets, 1);
        expect(viewModel.summary.totalSpent, 6.0);
        expect(viewModel.summary.totalWon, 1000.0);
        expect(viewModel.summary.pendingPrizeConfirmations, 0);

        // Filtro Teimosinha
        viewModel.setFilter(TicketModalityFilter.teimosinha);
        await tester.pumpAndSettle();
        expect(viewModel.summary.totalTickets, 1);
        expect(viewModel.summary.totalSpent, 12.0);
        expect(viewModel.summary.totalWon, 1000.0);
        expect(viewModel.summary.pendingPrizeConfirmations, 1);

        // Filtro Bolão (2/10 de R$ 1000 = R$ 200)
        viewModel.setFilter(TicketModalityFilter.bolao);
        await tester.pumpAndSettle();
        expect(viewModel.summary.totalTickets, 1);
        expect(viewModel.summary.totalSpent, 20.0);
        expect(viewModel.summary.totalWon, 200.0);
      },
    );

    test('restaura backup JSON completo via FinanceSettingsViewModel', () async {
      const backupService = BackupService();
      final backupJson = backupService.exportToJson(
        tickets: [
          Ticket(
            id: 'restored-t1',
            title: 'Bilhete Restaurado',
            startContest: 500,
            contestCount: 1,
            games: [
              TicketGame(id: 'restored-g1', numbers: const [2, 4, 6, 8, 10, 12]),
            ],
            amountPaid: 6.5,
            createdAt: DateTime.utc(2025, 4, 1),
          ),
        ],
        favorites: [
          FavoriteGame(
            id: 'restored-f1',
            name: 'Fav Restaurado',
            numbers: const [1, 3, 5, 7, 9, 11],
            createdAt: DateTime.utc(2025, 4, 2),
          ),
        ],
        manualDraws: [
          DrawResult.manualProvisional(
            contestNumber: 500,
            numbers: const [2, 4, 6, 8, 10, 12],
            senaPrize: 5000000.0,
          ),
        ],
        settings: const {
          SettingsRepository.simpleBetPriceKey: '7.5',
          SettingsRepository.themeModeKey: 'dark',
        },
        exportedAt: DateTime.utc(2025, 4, 3),
      );

      final viewModel = FinanceSettingsViewModel(
        ticketRepository: ticketRepository,
        drawRepository: drawRepository,
        favoriteGameRepository: favoriteRepository,
        settingsRepository: settingsRepository,
      );
      addTearDown(viewModel.dispose);

      await viewModel.restoreFromBackupJson(backupJson);

      expect(viewModel.errorMessage, isNull);
      expect(viewModel.statusMessage, contains('Backup restaurado'));
      expect(viewModel.simpleBetPrice, 7.5);
      expect(viewModel.themeMode, 'dark');

      final tickets = await ticketRepository.getAllTickets();
      expect(tickets, hasLength(1));
      expect(tickets.first.id, 'restored-t1');

      final favorites = await favoriteRepository.getAllFavorites();
      expect(favorites, hasLength(1));
      expect(favorites.first.name, 'Fav Restaurado');

      final draw = await drawRepository.getDraw(500);
      expect(draw, isNotNull);
      expect(draw!.isProvisionalManual, isTrue);

      // Verifica exportação CSV também
      final csv = await viewModel.buildTicketsCsv();
      expect(csv, contains('restored-t1'));
      expect(csv, contains('Bilhete Restaurado'));
    });
  });
}
