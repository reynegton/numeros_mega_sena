import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/backup_service.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/prize_calculator.dart';
import 'package:mega_sena_conferencia/ui/features/settings/view_models/settings_view_model.dart';

class _FakeLotteryApiService extends LotteryApiService {
  _FakeLotteryApiService({this.byContest = const {}});

  final Map<int, DrawResult> byContest;

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => throw UnimplementedError();

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final draw = byContest[contestNumber];
    if (draw == null) {
      throw UnimplementedError();
    }
    return draw;
  }

  @override
  Future<List<DrawResult>> fetchFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => const [];
}

class _ControlledSettingsRepository extends SettingsRepository {
  _ControlledSettingsRepository(
    super.db, {
    required this.priceController,
    required this.themeController,
    this.throwOnSetPrice = false,
  });

  final StreamController<double> priceController;
  final StreamController<String> themeController;
  final bool throwOnSetPrice;

  @override
  Stream<double> watchSimpleBetPrice() => priceController.stream;

  @override
  Stream<String> watchThemeMode() => themeController.stream;

  @override
  Future<void> setSimpleBetPrice(double price) async {
    if (throwOnSetPrice) {
      throw StateError('erro ao salvar preço');
    }
    await super.setSimpleBetPrice(price);
  }
}

class _ControlledTicketRepository extends TicketRepository {
  _ControlledTicketRepository(
    super.db, {
    this.replaceCompleter,
    this.throwOnReplace = false,
  });

  final Completer<void>? replaceCompleter;
  final bool throwOnReplace;
  int replaceCalls = 0;

  @override
  Future<void> replaceAllTickets(List<Ticket> tickets) async {
    replaceCalls++;
    if (throwOnReplace) {
      throw StateError('erro ao substituir bilhetes');
    }
    if (replaceCompleter != null) {
      await replaceCompleter!.future;
    }
    await super.replaceAllTickets(tickets);
  }
}

Future<void> _pumpEventQueue() => Future<void>.delayed(Duration.zero);

void main() {
  late AppDatabase db;
  late DrawRepository drawRepository;
  late TicketRepository ticketRepository;
  late FavoriteGameRepository favoriteRepository;
  late SettingsRepository settingsRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    drawRepository = DrawRepository(
      db: db,
      apiService: _FakeLotteryApiService(),
    );
    ticketRepository = TicketRepository(db);
    favoriteRepository = FavoriteGameRepository(db);
    settingsRepository = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SettingsViewModel', () {
    test(
      'carrega valores iniciais padrão e observa alterações do repositório',
      () async {
        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        await _pumpEventQueue();
        expect(viewModel.simpleBetPrice, PrizeCalculator.defaultSimpleBetPrice);
        expect(viewModel.themeMode, SettingsRepository.defaultThemeMode);
        expect(viewModel.statusMessage, isNull);
        expect(viewModel.errorMessage, isNull);
        expect(viewModel.isBusy, isFalse);

        await settingsRepository.setSimpleBetPrice(7.0);
        await settingsRepository.setThemeMode('dark');
        await _pumpEventQueue();

        expect(viewModel.simpleBetPrice, 7.0);
        expect(viewModel.themeMode, 'dark');
      },
    );

    test(
      'captura erros onError de watchSimpleBetPrice e watchThemeMode',
      () async {
        final priceController = StreamController<double>();
        final themeController = StreamController<String>();
        addTearDown(() async {
          await priceController.close();
          await themeController.close();
        });

        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: _ControlledSettingsRepository(
            db,
            priceController: priceController,
            themeController: themeController,
          ),
        );
        addTearDown(viewModel.dispose);

        priceController.addError(Exception('falha preço'));
        await _pumpEventQueue();
        expect(
          viewModel.errorMessage,
          contains('Erro ao carregar valor da aposta:'),
        );

        viewModel.clearMessages();
        expect(viewModel.errorMessage, isNull);

        themeController.addError(Exception('falha tema'));
        await _pumpEventQueue();
        expect(viewModel.errorMessage, contains('Erro ao carregar tema:'));
      },
    );

    test(
      'updateSimpleBetPrice valida entrada, persiste válidos e trata erro de persistência',
      () async {
        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        await _pumpEventQueue();

        await viewModel.updateSimpleBetPrice(8.5);
        expect(viewModel.simpleBetPrice, 8.5);
        expect(viewModel.statusMessage, 'Valor da aposta simples atualizado.');
        expect(viewModel.errorMessage, isNull);
        expect(await settingsRepository.getSimpleBetPrice(), 8.5);

        await viewModel.updateSimpleBetPrice(0.0);
        expect(viewModel.simpleBetPrice, 0.0);
        expect(viewModel.statusMessage, 'Valor da aposta simples atualizado.');
        expect(viewModel.errorMessage, isNull);

        for (final invalid in [-1.0, double.nan, double.infinity]) {
          await viewModel.updateSimpleBetPrice(invalid);
          expect(
            viewModel.errorMessage,
            'Informe um valor válido maior ou igual a zero.',
          );
          expect(viewModel.statusMessage, isNull);
          expect(viewModel.simpleBetPrice, 0.0);
        }

        // Erro de persistência limpa statusMessage anterior e preserva simpleBetPrice
        final priceController = StreamController<double>();
        final themeController = StreamController<String>();
        addTearDown(() async {
          await priceController.close();
          await themeController.close();
        });

        final failingViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: _ControlledSettingsRepository(
            db,
            priceController: priceController,
            themeController: themeController,
            throwOnSetPrice: true,
          ),
        );
        addTearDown(failingViewModel.dispose);

        priceController.add(6.5);
        await _pumpEventQueue();
        failingViewModel.setStatusMessage('Mensagem prévia');

        await failingViewModel.updateSimpleBetPrice(10.0);
        expect(failingViewModel.simpleBetPrice, 6.5);
        expect(failingViewModel.statusMessage, isNull);
        expect(
          failingViewModel.errorMessage,
          contains('Erro ao atualizar valor da aposta:'),
        );
      },
    );

    test(
      'updateThemeMode atualiza tema válido e limpa statusMessage em erro',
      () async {
        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        await _pumpEventQueue();

        await viewModel.updateThemeMode('light');
        expect(viewModel.themeMode, 'light');
        expect(viewModel.statusMessage, 'Tema atualizado.');
        expect(viewModel.errorMessage, isNull);
        expect(await settingsRepository.getThemeMode(), 'light');

        await viewModel.updateThemeMode('invalid_mode');
        expect(viewModel.statusMessage, isNull);
        expect(viewModel.errorMessage, contains('Erro ao atualizar tema:'));
        expect(viewModel.themeMode, 'light');
      },
    );

    test(
      'buildBackupJson exclui sorteios oficiais (api) e buildTicketsCsv exporta bilhetes',
      () async {
        final apiDrawRepository = DrawRepository(
          db: db,
          apiService: _FakeLotteryApiService(
            byContest: {
              401: DrawResult(
                contestNumber: 401,
                numbers: const [2, 4, 6, 8, 10, 12],
                source: DrawSource.api,
              ),
            },
          ),
        );

        await ticketRepository.saveTicket(
          Ticket(
            id: 't-export',
            title: 'Bilhete Exportação',
            startContest: 400,
            contestCount: 1,
            games: [
              TicketGame(id: 'g-1', numbers: const [1, 2, 3, 4, 5, 6]),
            ],
            amountPaid: 6.0,
            createdAt: DateTime.utc(2025, 4, 1),
          ),
        );
        await favoriteRepository.saveFavorite(
          FavoriteGame(
            id: 'f-export',
            name: 'Favorito Exportação',
            numbers: const [10, 20, 30, 40, 50, 60],
            createdAt: DateTime.utc(2025, 4, 1),
          ),
        );
        await apiDrawRepository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 400,
            numbers: const [1, 2, 3, 4, 5, 6],
          ),
        );
        await apiDrawRepository.syncContest(401);
        await settingsRepository.setSimpleBetPrice(7.25);

        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: apiDrawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        final json = await viewModel.buildBackupJson();
        final snapshot = const BackupService().importFromJson(json);
        expect(snapshot.tickets, hasLength(1));
        expect(snapshot.tickets.first.id, 't-export');
        expect(snapshot.favorites, hasLength(1));
        expect(snapshot.favorites.first.id, 'f-export');
        expect(snapshot.manualDraws, hasLength(1));
        expect(snapshot.manualDraws.first.contestNumber, 400);
        expect(snapshot.manualDraws.first.source, DrawSource.manual);
        expect(
          snapshot.settings[SettingsRepository.simpleBetPriceKey],
          '7.25',
        );

        final csv = await viewModel.buildTicketsCsv();
        expect(csv, contains('t-export'));
        expect(csv, contains('Bilhete Exportação'));
      },
    );

    test(
      'restoreFromBackupJson restaura backup válido e trata BackupFormatException',
      () async {
        const backupService = BackupService();
        final backupJson = backupService.exportToJson(
          tickets: [
            Ticket(
              id: 'restored-t1',
              title: 'Bilhete Restaurado',
              startContest: 500,
              contestCount: 1,
              games: [
                TicketGame(
                  id: 'restored-g1',
                  numbers: const [2, 4, 6, 8, 10, 12],
                ),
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

        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        final busyStates = <bool>[];
        viewModel.addListener(() => busyStates.add(viewModel.isBusy));

        await viewModel.restoreFromBackupJson(backupJson);

        expect(busyStates.first, isTrue);
        expect(viewModel.isBusy, isFalse);
        expect(viewModel.errorMessage, isNull);
        expect(
          viewModel.statusMessage,
          'Backup restaurado: 1 bilhete(s), 1 favorito(s) e 1 sorteio(s) manual(is).',
        );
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

        // JSON inválido deve capturar BackupFormatException
        await viewModel.restoreFromBackupJson('{"invalid": true}');
        expect(viewModel.isBusy, isFalse);
        expect(viewModel.statusMessage, isNull);
        expect(viewModel.errorMessage, isNotNull);
        expect(viewModel.errorMessage, isNot(contains('BackupFormatException')));
      },
    );

    test(
      'restoreFromBackupJson ignora chamada concorrente enquanto isBusy e trata erro genérico',
      () async {
        const backupService = BackupService();
        final backupJson = backupService.exportToJson(
          tickets: const [],
          favorites: const [],
          manualDraws: const [],
          settings: const {},
          exportedAt: DateTime.utc(2025, 4, 3),
        );

        final completer = Completer<void>();
        final controlledTicketRepo = _ControlledTicketRepository(
          db,
          replaceCompleter: completer,
        );
        final viewModel = SettingsViewModel(
          ticketRepository: controlledTicketRepo,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        final firstCall = viewModel.restoreFromBackupJson(backupJson);
        expect(viewModel.isBusy, isTrue);
        expect(controlledTicketRepo.replaceCalls, 1);

        // Segunda chamada simultânea deve retornar imediatamente sem executar nem zerar isBusy
        await viewModel.restoreFromBackupJson(backupJson);
        expect(viewModel.isBusy, isTrue);
        expect(controlledTicketRepo.replaceCalls, 1);

        completer.complete();
        await firstCall;
        expect(viewModel.isBusy, isFalse);
        expect(controlledTicketRepo.replaceCalls, 1);

        // Erro genérico (não-BackupFormatException)
        final failingTicketRepo = _ControlledTicketRepository(
          db,
          throwOnReplace: true,
        );
        final failingViewModel = SettingsViewModel(
          ticketRepository: failingTicketRepo,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(failingViewModel.dispose);

        failingViewModel.setStatusMessage('Status prévio');
        await failingViewModel.restoreFromBackupJson(backupJson);

        expect(failingViewModel.isBusy, isFalse);
        expect(failingViewModel.statusMessage, isNull);
        expect(
          failingViewModel.errorMessage,
          contains('Falha ao restaurar backup:'),
        );
      },
    );

    test(
      'setStatusMessage, setErrorMessage e clearMessages gerenciam mensagens',
      () async {
        final viewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(viewModel.dispose);

        viewModel.setStatusMessage('Exportado');
        expect(viewModel.statusMessage, 'Exportado');
        expect(viewModel.errorMessage, isNull);

        viewModel.setErrorMessage('Falhou');
        expect(viewModel.errorMessage, 'Falhou');
        expect(viewModel.statusMessage, isNull);

        viewModel.setStatusMessage('Ok novamente');
        expect(viewModel.statusMessage, 'Ok novamente');
        expect(viewModel.errorMessage, isNull);

        viewModel.clearMessages();
        expect(viewModel.statusMessage, isNull);
        expect(viewModel.errorMessage, isNull);
      },
    );

    test('dispose cancela assinaturas e evita notificações após descarte', () async {
      final priceController = StreamController<double>();
      final themeController = StreamController<String>();
      addTearDown(() async {
        await priceController.close();
        await themeController.close();
      });

      final viewModel = SettingsViewModel(
        ticketRepository: ticketRepository,
        favoriteGameRepository: favoriteRepository,
        drawRepository: drawRepository,
        settingsRepository: _ControlledSettingsRepository(
          db,
          priceController: priceController,
          themeController: themeController,
        ),
      );

      var notifications = 0;
      viewModel.addListener(() => notifications++);

      expect(priceController.hasListener, isTrue);
      expect(themeController.hasListener, isTrue);

      priceController.add(6.0);
      themeController.add('system');
      await _pumpEventQueue();
      final countBeforeDispose = notifications;

      viewModel.dispose();

      expect(priceController.hasListener, isFalse);
      expect(themeController.hasListener, isFalse);

      priceController.add(9.0);
      themeController.add('dark');
      await _pumpEventQueue();

      expect(notifications, countBeforeDispose);
    });
  });
}
