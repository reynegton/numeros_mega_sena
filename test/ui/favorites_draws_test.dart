import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/features/draws/view_models/draws_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/draws/views/draws_view.dart';
import 'package:mega_sena_conferencia/ui/features/favorites/view_models/favorites_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/favorites/views/favorites_view.dart';

Map<String, dynamic> _caixaPayload({
  required int numero,
  required List<String> dezenas,
  String dataApuracao = '10/04/2025',
  double senaPrize = 15000000.0,
  double quinaPrize = 45000.0,
  double quadraPrize = 950.0,
}) => {
  'numero': numero,
  'dataApuracao': dataApuracao,
  'listaDezenas': dezenas,
  'dezenasSorteadasOrdemSorteio': dezenas,
  'acumulado': false,
  'listaRateioPremio': [
    {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': senaPrize},
    {'faixa': 2, 'numeroDeGanhadores': 20, 'valorPremio': quinaPrize},
    {'faixa': 3, 'numeroDeGanhadores': 1500, 'valorPremio': quadraPrize},
  ],
  'numeroConcursoProximo': numero + 1,
  'dataProximoConcurso': '12/04/2025',
  'valorEstimadoProximoConcurso': 30000000.0,
  'valorAcumuladoProximoConcurso': 0.0,
};

http.Response _jsonResponse(Object payload, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(payload),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

Future<void> _pumpDb(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 80)),
  );
  await tester.pumpAndSettle();
}

void main() {
  late AppDatabase db;
  late FavoriteGameRepository favoriteRepository;
  late TicketRepository ticketRepository;
  late SettingsRepository settingsRepository;
  late DrawRepository drawRepository;
  late FavoritesViewModel favoritesViewModel;
  late DrawsViewModel drawsViewModel;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    favoriteRepository = FavoriteGameRepository(db);
    ticketRepository = TicketRepository(db);
    settingsRepository = SettingsRepository(db);
    final apiService = LotteryApiService(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/megasena')) {
          return _jsonResponse(
            _caixaPayload(
              numero: 2851,
              dezenas: ['02', '12', '24', '36', '48', '60'],
              dataApuracao: '12/04/2025',
            ),
          );
        }
        return _jsonResponse({}, statusCode: 404);
      }),
    );
    drawRepository = DrawRepository(db: db, apiService: apiService);
    favoritesViewModel = FavoritesViewModel(
      favoriteRepository: favoriteRepository,
      ticketRepository: ticketRepository,
      drawRepository: drawRepository,
      settingsRepository: settingsRepository,
    );
    drawsViewModel = DrawsViewModel(drawRepository: drawRepository);
  });

  tearDown(() async {
    favoritesViewModel.dispose();
    drawsViewModel.dispose();
    await db.close();
  });

  testWidgets('cria favorito pelo dialog com VolanteGrid e persiste', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(FavoritesView(viewModel: favoritesViewModel)));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum favorito cadastrado'), findsOneWidget);

    await tester.tap(find.text('Novo favorito'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome do favorito'),
      'Fixo Família',
    );
    for (final ball in ['01', '05', '10', '20', '30', '40']) {
      await tester.ensureVisible(find.text(ball));
      await tester.tap(find.text(ball));
      await tester.pump();
    }

    await tester.tap(find.text('Salvar'));
    await _pumpDb(tester);

    expect(find.byType(AlertDialog), findsNothing);
    final saved = await tester.runAsync(favoriteRepository.getAllFavorites);
    expect(
      saved,
      hasLength(1),
      reason: 'vmErr=${favoritesViewModel.errorMessage} vmLen=${favoritesViewModel.favorites.length}',
    );
    expect(saved!.first.name, 'Fixo Família');
    expect(saved.first.numbers, [1, 5, 10, 20, 30, 40]);
    await tester.pumpAndSettle();
    expect(
      find.text('Fixo Família'),
      findsOneWidget,
      reason: 'vmErr=${favoritesViewModel.errorMessage} vmLen=${favoritesViewModel.favorites.length}',
    );
  });

  testWidgets(
    'Apostar no próximo converte favorito em bilhete e dispara onTestInHistory',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(drawRepository.syncLatestDraw);
      final favorite = FavoriteGame(
        id: 'fav-1',
        name: 'Jogo Sorte',
        numbers: [2, 12, 24, 36, 48, 59],
        createdAt: DateTime(2025, 4, 1),
      );
      await tester.runAsync(() => favoriteRepository.saveFavorite(favorite));

      List<int>? testedNumbers;
      await tester.pumpWidget(
        _wrap(
          FavoritesView(
            viewModel: favoritesViewModel,
            onTestInHistory: (numbers) => testedNumbers = numbers,
          ),
        ),
      );
      await _pumpDb(tester);

      // Mostra destaque de acertos no último concurso (#2851 -> 5 acertos)
      expect(find.text('#2851: 5 acertos'), findsOneWidget);

      await tester.tap(find.text('Testar no histórico'));
      await tester.pump();
      expect(testedNumbers, [2, 12, 24, 36, 48, 59]);

      await tester.tap(find.text('Apostar no próximo'));
      await _pumpDb(tester);

      final tickets = await tester.runAsync(ticketRepository.getAllTickets);
      expect(tickets, hasLength(1));
      expect(tickets!.first.startContest, 2852);
      expect(tickets.first.games.first.numbers, [2, 12, 24, 36, 48, 59]);
      expect(tickets.first.amountPaid, 6.0);
      expect(find.byType(SnackBar), findsOneWidget);
    },
  );

  testWidgets(
    'cadastra sorteio manual provisório, exibe selo e filtra por concurso/data',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(drawRepository.syncLatestDraw);

      await tester.pumpWidget(_wrap(DrawsView(viewModel: drawsViewModel)));
      await _pumpDb(tester);

      expect(find.text('Concurso #2851'), findsOneWidget);
      expect(find.text('Oficial'), findsOneWidget);

      await tester.tap(find.text('Novo Manual / Provisório'));
      await tester.pumpAndSettle();

      // Número do concurso vem pré-sugerido como último + 1 (2852)
      final contestField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Número do concurso'),
      );
      expect(contestField.controller?.text, '2852');

      await tester.enterText(
        find.widgetWithText(TextField, 'Data (opcional)'),
        '15/04/2025',
      );
      for (final ball in ['03', '09', '15', '21', '33', '55']) {
        await tester.ensureVisible(find.text(ball));
        await tester.tap(find.text(ball));
        await tester.pump();
      }

      await tester.tap(find.text('Salvar'));
      await _pumpDb(tester);

      expect(find.text('Concurso #2852'), findsOneWidget);
      expect(find.text('Manual / Provisório'), findsOneWidget);
      expect(find.text('Sem rateio'), findsOneWidget);

      // Filtrar por data dd/MM/yyyy
      await tester.enterText(
        find.byType(TextField).first,
        '15/04/2025',
      );
      await tester.pumpAndSettle();

      expect(find.text('Concurso #2852'), findsOneWidget);
      expect(find.text('Concurso #2851'), findsNothing);

      // Filtrar por número do concurso
      await tester.enterText(find.byType(TextField).first, '2851');
      await tester.pumpAndSettle();

      expect(find.text('Concurso #2851'), findsOneWidget);
      expect(find.text('Concurso #2852'), findsNothing);
    },
  );

  testWidgets(
    'exibe alerta de divergência quando sincronização oficial substitui manual',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(
        () => drawRepository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2851,
            numbers: [1, 12, 24, 36, 48, 59],
            drawDate: DateTime(2025, 4, 12),
          ),
        ),
      );

      await tester.pumpWidget(_wrap(DrawsView(viewModel: drawsViewModel)));
      await _pumpDb(tester);

      expect(find.text('Manual / Provisório'), findsOneWidget);

      await tester.tap(find.text('Sincronizar último'));
      await _pumpDb(tester);

      expect(
        find.text('Divergência detectada no concurso #2851'),
        findsOneWidget,
      );
      expect(find.text('Oficial'), findsOneWidget);

      await tester.tap(find.byTooltip('Fechar alerta'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('divergence_alert_banner')), findsNothing);
    },
  );

  testWidgets(
    'dialogo Buscar concurso específico cancela e submete sem erro de controller',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrap(DrawsView(viewModel: drawsViewModel)));
      await _pumpDb(tester);

      await tester.tap(find.text('Buscar concurso específico'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Buscar concurso específico'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Número do concurso'),
        '2851',
      );
      await tester.tap(find.text('Buscar'));
      await _pumpDb(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
