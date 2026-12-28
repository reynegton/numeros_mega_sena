import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/dashboard_view.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/quick_check_sheet.dart';

Map<String, dynamic> _caixaPayload({
  required int numero,
  required List<String> dezenas,
  bool acumulado = false,
  double senaPrize = 15000000.0,
  double quinaPrize = 45000.0,
  double quadraPrize = 950.0,
  double estimatedNextPrize = 38000000.0,
}) => {
  'numero': numero,
  'dataApuracao': '10/04/2025',
  'listaDezenas': dezenas,
  'dezenasSorteadasOrdemSorteio': dezenas.reversed.toList(),
  'acumulado': acumulado,
  'listaRateioPremio': [
    {
      'faixa': 1,
      'numeroDeGanhadores': acumulado ? 0 : 1,
      'valorPremio': senaPrize,
    },
    {'faixa': 2, 'numeroDeGanhadores': 40, 'valorPremio': quinaPrize},
    {'faixa': 3, 'numeroDeGanhadores': 3100, 'valorPremio': quadraPrize},
  ],
  'numeroConcursoProximo': numero + 1,
  'dataProximoConcurso': '12/04/2025',
  'valorEstimadoProximoConcurso': estimatedNextPrize,
  'valorAcumuladoProximoConcurso': acumulado ? 32000000.0 : 0.0,
};

http.Response _jsonResponse(Object payload, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(payload),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  late AppDatabase db;
  late DrawRepository drawRepository;
  late TicketRepository ticketRepository;
  late FavoriteGameRepository favoriteRepository;
  late DashboardViewModel viewModel;

  Future<void> setUpHarness(MockClient client) async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final apiService = LotteryApiService(client: client);
    drawRepository = DrawRepository(db: db, apiService: apiService);
    ticketRepository = TicketRepository(db);
    favoriteRepository = FavoriteGameRepository(db);
    viewModel = DashboardViewModel(
      drawRepository: drawRepository,
      ticketRepository: ticketRepository,
      favoriteGameRepository: favoriteRepository,
    );
  }

  tearDown(() async {
    viewModel.dispose();
    await db.close();
  });

  Widget buildApp(DashboardViewModel vm) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: DashboardView(viewModel: vm)),
    );
  }

  testWidgets('renderiza ultimo concurso oficial, rateio e resumo de bilhetes',
      (tester) async {
    await setUpHarness(
      MockClient(
        (_) async => _jsonResponse(
          _caixaPayload(
            numero: 2850,
            dezenas: ['05', '12', '23', '34', '45', '56'],
          ),
        ),
      ),
    );

    await ticketRepository.saveTicket(
      Ticket(
        id: 't1',
        title: 'Bilhete da Sorte',
        startContest: 2850,
        games: [
          TicketGame(id: 'g1', numbers: [5, 12, 23, 34, 40, 50]),
        ],
        amountPaid: 5.0,
        createdAt: DateTime(2025, 4, 9),
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await viewModel.syncLatest();
    await tester.pumpAndSettle();

    expect(find.text('Concurso 2850'), findsOneWidget);
    expect(find.text('Oficial'), findsOneWidget);
    expect(find.text('10/04/2025'), findsOneWidget);
    expect(find.text('05'), findsOneWidget);
    expect(find.text('56'), findsOneWidget);
    expect(find.text('Sena'), findsOneWidget);
    expect(find.text('Quina'), findsOneWidget);
    expect(find.text('Quadra'), findsOneWidget);
    expect(find.text('Próximo: Concurso 2851'), findsOneWidget);
    expect(find.text('Bilhete da Sorte'), findsOneWidget);
    expect(find.text('Premiado'), findsOneWidget);
    expect(find.text('1 Quadra(s)'), findsOneWidget);
  });

  testWidgets('exibe alerta de divergencia apos sincronizar manual divergente e permite dispensar',
      (tester) async {
    await setUpHarness(
      MockClient(
        (_) async => _jsonResponse(
          _caixaPayload(
            numero: 2850,
            dezenas: ['05', '12', '23', '34', '45', '56'],
          ),
        ),
      ),
    );

    await drawRepository.saveManualDraw(
      DrawResult.manualProvisional(
        contestNumber: 2850,
        numbers: [5, 12, 23, 34, 40, 50],
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    expect(find.text('Manual / Provisório'), findsOneWidget);

    await tester.tap(find.text('Sincronizar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('divergence_alert_banner')), findsOneWidget);
    expect(find.text('Divergência no concurso 2850'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Oficial'), findsWidgets);

    await tester.tap(find.text('Dispensar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('divergence_alert_banner')), findsNothing);
  });

  testWidgets('abre QuickCheckSheet e simula dezenas sem gravar no banco',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await drawRepository.saveManualDraw(
      DrawResult.manualProvisional(
        contestNumber: 2850,
        numbers: [1, 2, 3, 4, 5, 6],
      ),
    );
    await ticketRepository.saveTicket(
      Ticket(
        id: 't1',
        title: 'Meu Bilhete',
        startContest: 2851,
        games: [
          TicketGame(id: 'g1', numbers: [10, 11, 12, 13, 14, 15]),
        ],
        amountPaid: 5.0,
        createdAt: DateTime(2025, 4, 10),
      ),
    );
    await favoriteRepository.saveFavorite(
      FavoriteGame(
        id: 'f1',
        name: 'Favorito Ouro',
        numbers: [10, 11, 12, 13, 20, 21],
        createdAt: DateTime(2025, 4, 10),
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    expect(find.byType(QuickCheckSheet), findsOneWidget);
    expect(find.text('Testar sem salvar'), findsOneWidget);
    expect(find.text('Salvar como Manual / Provisório'), findsOneWidget);

    for (final ball in ['10', '11', '12', '13', '14', '15']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Resultado da simulação (não salvo)'), findsOneWidget);
    expect(find.text('Meu Bilhete'), findsOneWidget);
    expect(find.text('Sena (6)'), findsOneWidget);
    expect(find.text('Favorito Ouro'), findsOneWidget);
    expect(find.text('Quadra (4)'), findsOneWidget);

    // Garante que nada foi persistido como concurso 2851
    final draws = await drawRepository.getAllDraws();
    expect(draws.map((d) => d.contestNumber).toList(), [2850]);
  });

  testWidgets('salva resultado manual provisorio com concurso sugerido e rateio opcional',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await drawRepository.saveManualDraw(
      DrawResult.manualProvisional(
        contestNumber: 2850,
        numbers: [1, 2, 3, 4, 5, 6],
      ),
    );
    await ticketRepository.saveTicket(
      Ticket(
        id: 't1',
        title: 'Bilhete Manual',
        startContest: 2851,
        games: [
          TicketGame(id: 'g1', numbers: [10, 11, 12, 13, 20, 21]),
        ],
        amountPaid: 5.0,
        createdAt: DateTime(2025, 4, 10),
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar como Manual / Provisório'));
    await tester.pumpAndSettle();

    final contestField = tester.widget<TextFormField>(
      find.byKey(const Key('manual_contest_field')),
    );
    expect(contestField.controller?.text, '2851');

    for (final ball in ['10', '11', '12', '13', '14', '15']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    await tester.ensureVisible(find.byKey(const Key('optional_prize_tile')));
    await tester.tap(find.byKey(const Key('optional_prize_tile')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('manual_quadra_prize_field')),
    );
    await tester.enterText(
      find.byKey(const Key('manual_quadra_prize_field')),
      '1200,50',
    );

    await tester.ensureVisible(find.byKey(const Key('save_manual_button')));
    await tester.tap(find.byKey(const Key('save_manual_button')));
    await tester.pumpAndSettle();

    final saved = await drawRepository.getDraw(2851);
    expect(saved, isNotNull);
    expect(saved!.source, DrawSource.manual);
    expect(saved.numbers, [10, 11, 12, 13, 14, 15]);
    expect(saved.quadraPrize, 1200.50);

    expect(find.text('Concurso 2851'), findsOneWidget);
    expect(find.text('Manual / Provisório'), findsOneWidget);
    expect(find.text('Bilhete Manual'), findsOneWidget);
    expect(find.text('Premiado'), findsOneWidget);
  });
}
