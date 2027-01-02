import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/app_update_service.dart';
import 'package:mega_sena_conferencia/data/services/backup_service.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/core/services/file_picker_service.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/features/finance/view_models/finance_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/finance/views/finance_settings_view.dart';
import 'package:mega_sena_conferencia/ui/features/history/view_models/history_check_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/history/views/history_check_view.dart';
import 'package:mega_sena_conferencia/ui/features/settings/view_models/app_update_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/settings/view_models/settings_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/settings/views/settings_view.dart';

class _FakeLotteryApiService extends LotteryApiService {
  _FakeLotteryApiService({
    this.byContest = const {},
    this.compactHistory = const [],
  });

  final Map<int, DrawResult> byContest;
  final List<DrawResult> compactHistory;

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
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
  Future<List<DrawResult>> fetchFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    return compactHistory;
  }
}

class _FakeAndroidUpdatePlatform implements AndroidUpdatePlatform {
  _FakeAndroidUpdatePlatform({
    required this.updatesDir,
    this.installOutcome = ApkInstallOutcome.permissionRequired,
  });

  final Directory updatesDir;
  ApkInstallOutcome installOutcome;
  int openSettingsCalls = 0;
  final List<String> openedUrls = [];

  @override
  bool get isAndroid => true;

  @override
  Future<AppVersionInfo> getAppVersion() async {
    return const AppVersionInfo(versionName: '1.0.0', versionCode: 1);
  }

  @override
  Future<bool> canRequestPackageInstalls() async =>
      installOutcome == ApkInstallOutcome.started;

  @override
  Future<void> openUnknownAppSourcesSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    openedUrls.add(url);
    return true;
  }

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    return installOutcome;
  }

  @override
  Future<Directory> getUpdatesDirectory() async {
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    return updatesDir;
  }
}

class _FakeNonAndroidUpdatePlatform implements AndroidUpdatePlatform {
  const _FakeNonAndroidUpdatePlatform();

  @override
  bool get isAndroid => false;

  @override
  Future<AppVersionInfo> getAppVersion() async {
    return const AppVersionInfo(versionName: '1.0.0', versionCode: 1);
  }

  @override
  Future<bool> canRequestPackageInstalls() async => false;

  @override
  Future<void> openUnknownAppSourcesSettings() async {}

  @override
  Future<bool> openExternalUrl(String url) async => false;

  @override
  Future<ApkInstallOutcome> installApk(String filePath) async {
    return ApkInstallOutcome.unsupportedPlatform;
  }

  @override
  Future<Directory> getUpdatesDirectory() async {
    throw UnsupportedError('Não disponível fora do Android.');
  }
}

class _FakeFilePickerService implements FilePickerService {
  _FakeFilePickerService({
    this.pickedContent,
    this.saveResult = 'saved-uri',
    this.pickCompleter,
  });

  String? pickedContent;
  String? saveResult;
  final Completer<String?>? pickCompleter;
  Object? errorToThrow;

  int saveCallCount = 0;
  String? lastSaveDialogTitle;
  String? lastSaveFileName;
  String? lastSavedContent;
  List<String>? lastSaveAllowedExtensions;

  int pickCallCount = 0;
  String? lastPickDialogTitle;
  List<String>? lastPickAllowedExtensions;
  bool? lastPickAllowMalformed;

  @override
  Future<String?> saveTextFile({
    required String dialogTitle,
    required String fileName,
    required String content,
    required List<String> allowedExtensions,
  }) async {
    saveCallCount++;
    lastSaveDialogTitle = dialogTitle;
    lastSaveFileName = fileName;
    lastSavedContent = content;
    lastSaveAllowedExtensions = allowedExtensions;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return saveResult;
  }

  @override
  Future<String?> pickTextFile({
    required String dialogTitle,
    required List<String> allowedExtensions,
    bool allowMalformed = false,
  }) async {
    pickCallCount++;
    lastPickDialogTitle = dialogTitle;
    lastPickAllowedExtensions = allowedExtensions;
    lastPickAllowMalformed = allowMalformed;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    if (pickCompleter != null) {
      return pickCompleter!.future;
    }
    return pickedContent;
  }
}

class _ControlledTicketRepository extends TicketRepository {
  _ControlledTicketRepository(
    super.db, {
    this.getAllCompleter,
    this.replaceCompleter,
  });

  final Completer<List<Ticket>>? getAllCompleter;
  final Completer<void>? replaceCompleter;

  @override
  Future<List<Ticket>> getAllTickets() async {
    if (getAllCompleter != null) {
      return getAllCompleter!.future;
    }
    return super.getAllTickets();
  }

  @override
  Future<void> replaceAllTickets(List<Ticket> tickets) async {
    if (replaceCompleter != null) {
      await replaceCompleter!.future;
    }
    await super.replaceAllTickets(tickets);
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

    testWidgets(
      'alterna modalidade no HistoryCheckView: Lotomania (00-99 e cache incremental) e Dupla Sena (2º sorteio)',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 2700,
            gameType: LotteryGameType.lotomania,
            numbers: List<int>.generate(20, (i) => i),
            source: DrawSource.api,
          ),
        );
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 2800,
            gameType: LotteryGameType.duplaSena,
            numbers: const [1, 2, 3, 10, 20, 30],
            secondaryNumbers: const [1, 2, 3, 4, 5, 40],
            source: DrawSource.api,
          ),
        );

        final viewModel = HistoryCheckViewModel(
          drawRepository: drawRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(viewModel.dispose);

        await tester.pumpWidget(
          wrapView(HistoryCheckView(viewModel: viewModel)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sincronizar histórico completo'), findsOneWidget);

        // Alterna para Lotomania via LotteryFilterBar
        await tester.tap(find.text('Lotomania'));
        await tester.pumpAndSettle();

        expect(find.text('Sincronizar histórico completo'), findsNothing);
        expect(find.textContaining('Cache local incremental'), findsOneWidget);
        expect(find.text('00'), findsOneWidget);
        expect(find.text('99'), findsOneWidget);

        viewModel.setSelectedNumbers(List<int>.generate(50, (i) => i));
        await tester.pumpAndSettle();
        final checkButton = find.text('Conferir no histórico');
        await tester.ensureVisible(checkButton);
        await tester.tap(checkButton);
        await tester.pumpAndSettle();

        expect(find.text('20 acertos'), findsNWidgets(2));
        expect(find.text('0 acertos'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Alterna para Dupla Sena e verifica 1º e 2º sorteios
        final duplaChip = find.text('Dupla Sena');
        await tester.ensureVisible(duplaChip);
        await tester.tap(duplaChip);
        await tester.pumpAndSettle();

        viewModel.setSelectedNumbers(const [1, 2, 3, 4, 5, 6]);
        await tester.pumpAndSettle();
        await tester.ensureVisible(checkButton);
        await tester.tap(checkButton);
        await tester.pumpAndSettle();

        expect(find.text('Ternos'), findsOneWidget);
        expect(find.text('1º sorteio (3 acertos)'), findsOneWidget);
        expect(find.text('2º sorteio (5 acertos)'), findsOneWidget);
        expect(find.text('Quina (5 acertos)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'inicia HistoryCheckView com initialGameType e preserva dezena 80 da Quina',
      (tester) async {
        await drawRepository.saveManualDraw(
          DrawResult(
            contestNumber: 6600,
            gameType: LotteryGameType.quina,
            numbers: const [5, 10, 20, 40, 80],
            source: DrawSource.api,
          ),
        );

        final viewModel = HistoryCheckViewModel(
          drawRepository: drawRepository,
          favoriteGameRepository: favoriteRepository,
        );
        addTearDown(viewModel.dispose);

        await tester.pumpWidget(
          wrapView(
            HistoryCheckView(
              viewModel: viewModel,
              initialNumbers: const [5, 10, 20, 40, 80],
              initialGameType: LotteryGameType.quina,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(viewModel.selectedGameType, LotteryGameType.quina);
        expect(viewModel.selectedNumbers, {5, 10, 20, 40, 80});
        expect(viewModel.report, isNotNull);
        expect(viewModel.report!.gameType, LotteryGameType.quina);
        expect(viewModel.report!.winningMatches, hasLength(1));
        expect(viewModel.report!.winningMatches.first.draw.contestNumber, 6600);
      },
    );
  });

  group('FinanceViewModel, SettingsViewModel, AppUpdateViewModel, FinanceView e SettingsView', () {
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

        final financeViewModel = FinanceViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
        );
        addTearDown(financeViewModel.dispose);

        await tester.pumpWidget(
          wrapView(
            FinanceView(
              financeViewModel: financeViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Todos: spent = 6 + 12 + 20 = 38; won = 1000 + 1000 + 200 = 2200; pending = 1
        expect(financeViewModel.summary.totalTickets, 3);
        expect(financeViewModel.summary.totalSpent, 38.0);
        expect(financeViewModel.summary.totalWon, 2200.0);
        expect(financeViewModel.summary.pendingPrizeConfirmations, 1);

        expect(find.text('Financeiro'), findsOneWidget);
        expect(find.text('Balanço Financeiro'), findsOneWidget);
        expect(
          find.textContaining('aguardando rateio oficial'),
          findsOneWidget,
        );
        expect(find.text('Preferências'), findsNothing);
        expect(find.text('Backup e Exportação'), findsNothing);
        expect(find.text('Atualizações do aplicativo'), findsNothing);

        // Filtro Avulso
        financeViewModel.setFilter(TicketModalityFilter.single);
        await tester.pumpAndSettle();
        expect(financeViewModel.summary.totalTickets, 1);
        expect(financeViewModel.summary.totalSpent, 6.0);
        expect(financeViewModel.summary.totalWon, 1000.0);
        expect(financeViewModel.summary.pendingPrizeConfirmations, 0);

        // Filtro Teimosinha
        financeViewModel.setFilter(TicketModalityFilter.teimosinha);
        await tester.pumpAndSettle();
        expect(financeViewModel.summary.totalTickets, 1);
        expect(financeViewModel.summary.totalSpent, 12.0);
        expect(financeViewModel.summary.totalWon, 1000.0);
        expect(financeViewModel.summary.pendingPrizeConfirmations, 1);

        // Filtro Bolão (2/10 de R$ 1000 = R$ 200)
        financeViewModel.setFilter(TicketModalityFilter.bolao);
        await tester.pumpAndSettle();
        expect(financeViewModel.summary.totalTickets, 1);
        expect(financeViewModel.summary.totalSpent, 20.0);
        expect(financeViewModel.summary.totalWon, 200.0);
      },
    );

    test('restaura backup JSON completo via SettingsViewModel', () async {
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

      final viewModel = SettingsViewModel(
        ticketRepository: ticketRepository,
        favoriteGameRepository: favoriteRepository,
        drawRepository: drawRepository,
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

    testWidgets(
      'exporta JSON/CSV e restaura backup via FilePickerService injetado',
      (tester) async {
        const backupService = BackupService();
        final backupJson = backupService.exportToJson(
          tickets: [
            Ticket(
              id: 'picked-t1',
              title: 'Bilhete Via Picker',
              startContest: 550,
              contestCount: 1,
              games: [
                TicketGame(id: 'picked-g1', numbers: const [1, 2, 3, 4, 5, 6]),
              ],
              amountPaid: 6.0,
              createdAt: DateTime.utc(2025, 5, 1),
            ),
          ],
          favorites: const [],
          manualDraws: const [],
          settings: const {
            SettingsRepository.simpleBetPriceKey: '8.0',
          },
          exportedAt: DateTime.utc(2025, 5, 2),
        );

        final fakeFilePicker = _FakeFilePickerService(pickedContent: backupJson);
        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
              filePickerService: fakeFilePicker,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Balanço Financeiro'), findsNothing);
        expect(find.text('Atualizações do aplicativo'), findsNothing);

        final importButton = find.text('Restaurar backup (.json)');
        await tester.ensureVisible(importButton);
        await tester.tap(importButton);
        await tester.pumpAndSettle();

        expect(fakeFilePicker.lastPickDialogTitle, 'Restaurar backup JSON');
        expect(fakeFilePicker.lastPickAllowedExtensions, ['json']);
        expect(fakeFilePicker.lastPickAllowMalformed, isFalse);
        expect(find.textContaining('Backup restaurado'), findsOneWidget);
        expect(settingsViewModel.simpleBetPrice, 8.0);

        final exportJsonButton = find.text('Exportar backup (.json)');
        await tester.ensureVisible(exportJsonButton);
        await tester.tap(exportJsonButton);
        await tester.pumpAndSettle();

        expect(fakeFilePicker.lastSaveFileName, 'mega-sena-backup.json');
        expect(fakeFilePicker.lastSaveAllowedExtensions, ['json']);
        expect(fakeFilePicker.lastSavedContent, contains('picked-t1'));
        expect(
          find.text('Backup JSON exportado com sucesso.'),
          findsOneWidget,
        );

        final exportCsvButton = find.text('Exportar bilhetes (.csv)');
        await tester.ensureVisible(exportCsvButton);
        await tester.tap(exportCsvButton);
        await tester.pumpAndSettle();

        expect(fakeFilePicker.lastSaveFileName, 'mega-sena-bilhetes.csv');
        expect(fakeFilePicker.lastSaveAllowedExtensions, ['csv']);
        expect(fakeFilePicker.lastSavedContent, contains('Bilhete Via Picker'));
        expect(find.text('Arquivo CSV exportado com sucesso.'), findsOneWidget);
      },
    );

    testWidgets(
      'trata cancelamento e erro do FilePickerService sem alterar dados',
      (tester) async {
        final fakeFilePicker = _FakeFilePickerService(
          pickedContent: null,
          saveResult: null,
        );
        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
              filePickerService: fakeFilePicker,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Cancelamentos (retorno null) não exibem status nem erro
        final importButton = find.text('Restaurar backup (.json)');
        await tester.ensureVisible(importButton);
        await tester.tap(importButton);
        await tester.pumpAndSettle();
        expect(settingsViewModel.statusMessage, isNull);
        expect(settingsViewModel.errorMessage, isNull);

        final exportJsonButton = find.text('Exportar backup (.json)');
        await tester.ensureVisible(exportJsonButton);
        await tester.tap(exportJsonButton);
        await tester.pumpAndSettle();
        expect(settingsViewModel.statusMessage, isNull);
        expect(settingsViewModel.errorMessage, isNull);

        final exportCsvButton = find.text('Exportar bilhetes (.csv)');
        await tester.ensureVisible(exportCsvButton);
        await tester.tap(exportCsvButton);
        await tester.pumpAndSettle();
        expect(settingsViewModel.statusMessage, isNull);
        expect(settingsViewModel.errorMessage, isNull);

        // Erros lançados pelo FilePickerService exibem banner de erro
        fakeFilePicker.errorToThrow = StateError('falha de disco');

        await tester.ensureVisible(importButton);
        await tester.tap(importButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Erro ao abrir arquivo de backup: Bad state: falha de disco'),
          findsOneWidget,
        );

        await tester.ensureVisible(exportJsonButton);
        await tester.tap(exportJsonButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Erro ao exportar backup JSON: Bad state: falha de disco'),
          findsOneWidget,
        );

        await tester.ensureVisible(exportCsvButton);
        await tester.tap(exportCsvButton);
        await tester.pumpAndSettle();
        expect(
          find.text('Erro ao exportar CSV: Bad state: falha de disco'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'desmontar view durante importação e exportação assíncronas pendentes não lança erro e preserva statusMessage',
      (tester) async {
        const backupService = BackupService();
        final backupJson = backupService.exportToJson(
          tickets: [
            Ticket(
              id: 'unmount-t1',
              title: 'Bilhete Após Desmontar',
              startContest: 600,
              contestCount: 1,
              games: [
                TicketGame(id: 'unmount-g1', numbers: const [1, 2, 3, 4, 5, 6]),
              ],
              amountPaid: 6.0,
              createdAt: DateTime.utc(2025, 6, 1),
            ),
          ],
          favorites: const [],
          manualDraws: const [],
          settings: const {
            SettingsRepository.simpleBetPriceKey: '9.5',
          },
          exportedAt: DateTime.utc(2025, 6, 2),
        );

        // 1. Desmonta enquanto restoreFromBackupJson ainda está pendente (via Provider<FilePickerService>)
        final replaceCompleter = Completer<void>();
        final controlledTicketRepo = _ControlledTicketRepository(
          db,
          replaceCompleter: replaceCompleter,
        );
        final fakeFilePicker = _FakeFilePickerService(pickedContent: backupJson);
        final settingsViewModel = SettingsViewModel(
          ticketRepository: controlledTicketRepo,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          Provider<FilePickerService>.value(
            value: fakeFilePicker,
            child: wrapView(
              SettingsView(
                settingsViewModel: settingsViewModel,
                appUpdateViewModel: appUpdateViewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final importButton = find.text('Restaurar backup (.json)');
        await tester.ensureVisible(importButton);
        await tester.tap(importButton);
        await tester.pump();

        expect(settingsViewModel.isBusy, isTrue);

        // Desmonta a árvore antes da conclusão da restauração
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        replaceCompleter.complete();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(settingsViewModel.errorMessage, isNull);
        expect(settingsViewModel.statusMessage, contains('Backup restaurado'));
        expect(settingsViewModel.simpleBetPrice, 9.5);

        // 2. Desmonta durante buildBackupJson antes de abrir saveTextFile
        final getAllCompleter = Completer<List<Ticket>>();
        final exportControlledRepo = _ControlledTicketRepository(
          db,
          getAllCompleter: getAllCompleter,
        );
        final exportSettingsViewModel = SettingsViewModel(
          ticketRepository: exportControlledRepo,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(exportSettingsViewModel.dispose);

        final exportPicker = _FakeFilePickerService();
        await tester.pumpWidget(
          Provider<FilePickerService>.value(
            value: exportPicker,
            child: wrapView(
              SettingsView(
                settingsViewModel: exportSettingsViewModel,
                appUpdateViewModel: appUpdateViewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final exportJsonButton = find.text('Exportar backup (.json)');
        await tester.ensureVisible(exportJsonButton);
        await tester.tap(exportJsonButton);
        await tester.pump();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        getAllCompleter.complete(const []);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(exportPicker.saveCallCount, 0);

        // 3. Desmonta enquanto pickTextFile ainda está pendente e conclui após desmontagem
        final pickCompleter = Completer<String?>();
        final delayedPicker = _FakeFilePickerService(
          pickCompleter: pickCompleter,
        );
        final delayedPickSettingsVm = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        addTearDown(delayedPickSettingsVm.dispose);

        await tester.pumpWidget(
          Provider<FilePickerService>.value(
            value: delayedPicker,
            child: wrapView(
              SettingsView(
                settingsViewModel: delayedPickSettingsVm,
                appUpdateViewModel: appUpdateViewModel,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Restaurar backup (.json)'));
        await tester.tap(find.text('Restaurar backup (.json)'));
        await tester.pump();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();

        pickCompleter.complete(backupJson);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(delayedPickSettingsVm.errorMessage, isNull);
        expect(delayedPickSettingsVm.statusMessage, contains('Backup restaurado'));
      },
    );

    testWidgets(
      'fluxo de atualização in-app em 400x800 sem overflow',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tempDir = await tester.runAsync(
          () => Directory.systemTemp.createTemp('finance_update_test_'),
        );
        addTearDown(() async {
          if (tempDir != null && await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final fakePlatform = _FakeAndroidUpdatePlatform(
          updatesDir: tempDir!,
          installOutcome: ApkInstallOutcome.permissionRequired,
        );

        final mockClient = MockClient.streaming((request, _) async {
          if (request.url.host == 'api.github.com') {
            final body = utf8.encode(
              jsonEncode([
                {
                  'tag_name': 'v1.1.0',
                  'name': 'v1.1.0',
                  'body': 'Melhorias de desempenho e correções.',
                  'html_url':
                      'https://github.com/reynegton/numeros_mega_sena/releases/tag/v1.1.0',
                  'assets': [
                    {
                      'name': 'mega-sena-release.apk',
                      'browser_download_url':
                          'https://example.com/mega-sena-release.apk',
                      'size': 32,
                    },
                  ],
                },
              ]),
            );
            return http.StreamedResponse(
              Stream.value(body),
              200,
              contentLength: body.length,
            );
          }

          final apkBytes = List<int>.filled(32, 7);
          return http.StreamedResponse(
            Stream.value(apkBytes),
            200,
            contentLength: apkBytes.length,
          );
        });

        final updateService = AppUpdateService(
          client: mockClient,
          platform: fakePlatform,
        );

        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: updateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          updateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Verificar atualizações
        final checkButton = find.text('Verificar atualizações');
        await tester.ensureVisible(checkButton);
        await tester.pumpAndSettle();
        await tester.tap(checkButton);
        await tester.pumpAndSettle();

        expect(find.text('Nova versão disponível: v1.1.0'), findsOneWidget);
        expect(
          find.text('Melhorias de desempenho e correções.'),
          findsWidgets,
        );

        // 2. Baixar e instalar quando permissão é necessária
        final downloadButton = find.text('Baixar e instalar atualização');
        await tester.ensureVisible(downloadButton);
        await tester.pumpAndSettle();
        await tester.runAsync(() => appUpdateViewModel.downloadAndInstallUpdate());
        await tester.pumpAndSettle();

        expect(find.text('Abrir permissões do Android'), findsOneWidget);
        expect(find.text('Instalar APK baixado'), findsOneWidget);

        // 3. Reinstalar após permissão concedida
        fakePlatform.installOutcome = ApkInstallOutcome.started;
        final retryButton = find.text('Instalar APK baixado');
        await tester.ensureVisible(retryButton);
        await tester.pumpAndSettle();
        await tester.tap(retryButton);
        await tester.pumpAndSettle();

        expect(find.text('Abrir permissões do Android'), findsNothing);
        expect(
          find.textContaining('Instalador do Android aberto'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AppUpdatesCard deduplica changelog repetido e torna link do GitHub clicável',
      (tester) async {
        const changelogUrl =
            'https://github.com/reynegton/numeros_mega_sena/compare/v2.0.0...v2.0.1';
        final tempDir = await tester.runAsync(
          () => Directory.systemTemp.createTemp('changelog_link_test_'),
        );
        addTearDown(() async {
          if (tempDir != null && await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final fakePlatform = _FakeAndroidUpdatePlatform(updatesDir: tempDir!);
        final mockClient = MockClient((_) async {
          return http.Response(
            jsonEncode([
              {
                'tag_name': 'v2.0.1',
                'name': 'v2.0.1',
                'body':
                    '**Full Changelog**: $changelogUrl\n\n**Full Changelog**: $changelogUrl',
                'html_url':
                    'https://github.com/reynegton/numeros_mega_sena/releases/tag/v2.0.1',
                'assets': [],
              },
            ]),
            200,
          );
        });
        final updateService = AppUpdateService(
          client: mockClient,
          platform: fakePlatform,
        );
        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: updateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          updateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.runAsync(() => appUpdateViewModel.checkForUpdates());
        await tester.pumpAndSettle();

        final notesFinder = find.textContaining(changelogUrl, findRichText: true);
        expect(notesFinder, findsWidgets);

        final richText = tester.widget<RichText>(notesFinder.first);
        final plainText = richText.text.toPlainText();
        expect(changelogUrl.allMatches(plainText).length, 1);
        expect(plainText.contains('**'), isFalse);

        TextSpan? linkSpan;
        richText.text.visitChildren((span) {
          if (span is TextSpan && span.text == changelogUrl) {
            linkSpan = span;
            return false;
          }
          return true;
        });

        expect(linkSpan, isNotNull);
        expect(linkSpan!.recognizer, isA<TapGestureRecognizer>());
        (linkSpan!.recognizer! as TapGestureRecognizer).onTap!();
        await tester.pump();

        expect(fakePlatform.openedUrls, [changelogUrl]);
      },
    );

    testWidgets(
      'AppUpdatesCard exibe fixo o histórico das últimas 5 builds mesmo sem atualização nova',
      (tester) async {
        final tempDir = await tester.runAsync(
          () => Directory.systemTemp.createTemp('recent_releases_test_'),
        );
        addTearDown(() async {
          if (tempDir != null && await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final fakePlatform = _FakeAndroidUpdatePlatform(updatesDir: tempDir!);
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/releases')) {
            return http.Response(
              jsonEncode([
                for (final tag in ['v2.0.1', 'v2.0.0', 'v1.2.0', 'v1.1.1', 'v1.0.0'])
                  {
                    'tag_name': tag,
                    'name': tag,
                    'draft': false,
                    'body':
                        '**Full Changelog**: https://github.com/reynegton/numeros_mega_sena/releases/tag/$tag',
                    'html_url':
                        'https://github.com/reynegton/numeros_mega_sena/releases/tag/$tag',
                    'published_at': '2026-12-30T20:00:00Z',
                    'assets': [],
                  },
              ]),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });
        final updateService = AppUpdateService(
          client: mockClient,
          platform: fakePlatform,
        );
        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: updateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          updateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Últimas versões'), findsOneWidget);
        expect(find.text('v2.0.1'), findsOneWidget);
        expect(find.text('v2.0.0'), findsOneWidget);
        expect(find.text('v1.2.0'), findsOneWidget);
        expect(find.text('v1.1.1'), findsOneWidget);
        expect(find.text('v1.0.0'), findsOneWidget);
        expect(find.text('Atual'), findsOneWidget);
      },
    );

    testWidgets(
      'FinanceView exibe LotteryFilterBar e Resumo por Modalidade clicável em 320x800 sem overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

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
            contestNumber: 20,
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
            createdAt: DateTime(2026, 1, 1),
          ),
        );
        await ticketRepository.saveTicket(
          Ticket(
            id: 'fin-loto',
            gameType: LotteryGameType.lotofacil,
            startContest: 20,
            games: [
              TicketGame(
                id: 'g-l',
                gameType: LotteryGameType.lotofacil,
                numbers: List<int>.generate(15, (i) => i + 1),
              ),
            ],
            amountPaid: 3.5,
            createdAt: DateTime(2026, 1, 2),
          ),
        );

        final financeViewModel = FinanceViewModel(
          ticketRepository: ticketRepository,
          drawRepository: drawRepository,
        );
        addTearDown(financeViewModel.dispose);

        await tester.pumpWidget(
          wrapView(FinanceView(financeViewModel: financeViewModel)),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Todas'), findsOneWidget);
        expect(find.text('Resumo por Modalidade'), findsOneWidget);

        final lotoSummaryTile = find.descendant(
          of: find.byType(InkWell),
          matching: find.text('Lotofácil'),
        );
        await tester.ensureVisible(lotoSummaryTile.last);
        await tester.tap(lotoSummaryTile.last);
        await tester.pumpAndSettle();

        expect(financeViewModel.gameTypeFilter, LotteryGameType.lotofacil);
        expect(find.text('Resumo por Modalidade'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SettingsView exibe 5 modalidades editáveis em 320x800, salva valores e restaura padrões',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Valores de Aposta Simples'), findsOneWidget);
        expect(find.text('Valor da aposta simples (6)'), findsNWidgets(2));
        expect(find.text('Valor da aposta simples (15)'), findsOneWidget);
        expect(find.text('Valor da aposta simples (5)'), findsOneWidget);
        expect(find.text('Valor da aposta simples (50)'), findsOneWidget);

        // Edita o valor da Lotofácil (campo 15 dezenas)
        final lotoField = find.widgetWithText(
          TextField,
          'Valor da aposta simples (15)',
        );
        await tester.ensureVisible(lotoField);
        await tester.enterText(lotoField, '4,50');

        final saveAllButton = find.text('Salvar valores');
        await tester.ensureVisible(saveAllButton);
        await tester.tap(saveAllButton);
        await tester.pumpAndSettle();

        expect(
          settingsViewModel.simpleBetPriceFor(LotteryGameType.lotofacil),
          4.5,
        );

        final resetButton = find.text('Restaurar padrões');
        await tester.ensureVisible(resetButton);
        await tester.tap(resetButton);
        await tester.pumpAndSettle();

        expect(
          settingsViewModel.simpleBetPriceFor(LotteryGameType.lotofacil),
          LotteryGameType.lotofacil.spec.defaultSimpleBetPrice,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SettingsView sincroniza preço customizado persistido e atualizado via stream sem erro de build',
      (tester) async {
        await settingsRepository.setSimpleBetPriceFor(
          LotteryGameType.lotofacil,
          4.5,
        );

        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final lotoField = tester.widget<TextField>(
          find.widgetWithText(TextField, 'Valor da aposta simples (15)'),
        );
        expect(lotoField.controller?.text, '4,50');

        // Atualização externa pelo repositório enquanto a view está montada
        await settingsRepository.setSimpleBetPriceFor(
          LotteryGameType.quina,
          5.25,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final quinaField = tester.widget<TextField>(
          find.widgetWithText(TextField, 'Valor da aposta simples (5)'),
        );
        expect(quinaField.controller?.text, '5,25');
      },
    );

    testWidgets(
      'SettingsView salva preço individual via tooltip e exibe banner de erro para valor inválido',
      (tester) async {
        final settingsViewModel = SettingsViewModel(
          ticketRepository: ticketRepository,
          favoriteGameRepository: favoriteRepository,
          drawRepository: drawRepository,
          settingsRepository: settingsRepository,
        );
        final appUpdateService = AppUpdateService(
          platform: const _FakeNonAndroidUpdatePlatform(),
        );
        final appUpdateViewModel = AppUpdateViewModel(
          appUpdateService: appUpdateService,
        );
        addTearDown(() {
          settingsViewModel.dispose();
          appUpdateViewModel.dispose();
          appUpdateService.close();
        });

        await tester.pumpWidget(
          wrapView(
            SettingsView(
              settingsViewModel: settingsViewModel,
              appUpdateViewModel: appUpdateViewModel,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final lotoFieldFinder = find.widgetWithText(
          TextField,
          'Valor da aposta simples (15)',
        );
        await tester.ensureVisible(lotoFieldFinder);
        await tester.enterText(lotoFieldFinder, '4,25');

        final saveLotoBtn = find.byTooltip('Salvar Lotofácil');
        await tester.ensureVisible(saveLotoBtn);
        await tester.tap(saveLotoBtn);
        await tester.pumpAndSettle();

        expect(
          settingsViewModel.simpleBetPriceFor(LotteryGameType.lotofacil),
          4.25,
        );
        expect(find.text('Valor da aposta simples atualizado.'), findsOneWidget);

        // Valor negativo via botão individual
        final quinaFieldFinder = find.widgetWithText(
          TextField,
          'Valor da aposta simples (5)',
        );
        await tester.ensureVisible(quinaFieldFinder);
        await tester.enterText(quinaFieldFinder, '-2,00');

        final saveQuinaBtn = find.byTooltip('Salvar Quina');
        await tester.ensureVisible(saveQuinaBtn);
        await tester.tap(saveQuinaBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Informe um valor válido maior ou igual a zero.'),
          findsOneWidget,
        );

        // Valor não numérico via botão individual
        await tester.ensureVisible(quinaFieldFinder);
        await tester.enterText(quinaFieldFinder, 'abc');
        await tester.ensureVisible(saveQuinaBtn);
        await tester.tap(saveQuinaBtn);
        await tester.pumpAndSettle();

        expect(find.text('Informe um valor numérico válido.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
