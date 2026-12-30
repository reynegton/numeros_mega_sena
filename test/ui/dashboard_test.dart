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
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/check_ticket_use_case.dart';
import 'package:mega_sena_conferencia/ui/core/formatters/brl_formatter.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/lottery_selector.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/dashboard_view.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/quick_check_sheet.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/widgets/latest_draw_card.dart';
import 'package:mega_sena_conferencia/ui/features/dashboard/views/widgets/latest_tickets_summary_section.dart';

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

  testWidgets(
      'visão consolidada multi-loteria alterna modalidades, exibe 2º sorteio, rateio dinâmico e badges nos bilhetes',
      (tester) async {
    await setUpHarness(
      MockClient((request) async {
        final path = request.url.path;
        if (path.endsWith('/megasena')) {
          return _jsonResponse(
            _caixaPayload(
              numero: 2850,
              dezenas: ['05', '12', '23', '34', '45', '56'],
            ),
          );
        }
        if (path.endsWith('/lotofacil')) {
          return _jsonResponse({
            'numero': 3300,
            'dataApuracao': '10/04/2025',
            'listaDezenas': List.generate(
              15,
              (i) => (i + 1).toString().padLeft(2, '0'),
            ),
            'acumulado': false,
            'listaRateioPremio': [
              {'faixa': 1, 'numeroDeGanhadores': 2, 'valorPremio': 1800000.0},
              {'faixa': 5, 'numeroDeGanhadores': 50000, 'valorPremio': 6.0},
            ],
            'numeroConcursoProximo': 3301,
            'valorEstimadoProximoConcurso': 1700000.0,
          });
        }
        if (path.endsWith('/quina')) {
          return _jsonResponse({
            'numero': 6600,
            'dataApuracao': '10/04/2025',
            'listaDezenas': ['05', '10', '15', '20', '25'],
            'acumulado': false,
            'listaRateioPremio': [
              {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': 500000.0},
            ],
            'numeroConcursoProximo': 6601,
          });
        }
        if (path.endsWith('/lotomania')) {
          return _jsonResponse({
            'numero': 2700,
            'dataApuracao': '10/04/2025',
            'listaDezenas': List.generate(
              20,
              (i) => i.toString().padLeft(2, '0'),
            ),
            'acumulado': false,
            'listaRateioPremio': [
              {'faixa': 1, 'numeroDeGanhadores': 0, 'valorPremio': 0.0},
              {'faixa': 6, 'numeroDeGanhadores': 3000, 'valorPremio': 12.0},
            ],
            'numeroConcursoProximo': 2701,
          });
        }
        if (path.endsWith('/duplasena')) {
          return _jsonResponse({
            'numero': 2800,
            'dataApuracao': '10/04/2025',
            'listaDezenas': ['01', '10', '20', '30', '40', '50'],
            'listaDezenasSegundoSorteio': ['02', '12', '22', '32', '42', '48'],
            'acumulado': false,
            'listaRateioPremio': [
              {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': 500000.0},
              {'faixa': 4, 'numeroDeGanhadores': 1200, 'valorPremio': 120.0},
              {'faixa': 5, 'numeroDeGanhadores': 1, 'valorPremio': 100000.0},
            ],
            'numeroConcursoProximo': 2801,
          });
        }
        return _jsonResponse({}, statusCode: 404);
      }),
    );

    await ticketRepository.saveTicket(
      Ticket(
        id: 't-loto',
        gameType: LotteryGameType.lotofacil,
        title: 'Bilhete Lotofácil',
        startContest: 3300,
        games: [
          TicketGame(
            id: 'g-loto',
            gameType: LotteryGameType.lotofacil,
            numbers: List.generate(15, (i) => i + 1),
          ),
        ],
        amountPaid: 3.5,
        createdAt: DateTime(2025, 4, 10),
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sync_all_latest_button')));
    await tester.pumpAndSettle();

    expect(viewModel.errorMessage, isNull);
    expect(find.byKey(const Key('dashboard_lottery_filter')), findsOneWidget);
    expect(find.text('Concurso 2850'), findsOneWidget);
    expect(find.text('Bilhete Lotofácil'), findsOneWidget);
    expect(find.text('1x 15 acertos'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('dashboard_lottery_filter')),
        matching: find.text('Lotofácil'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Concurso 3300'), findsOneWidget);
    expect(find.text('15 acertos'), findsOneWidget);
    expect(find.text('11 acertos'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('dashboard_lottery_filter')),
        matching: find.text('Dupla Sena'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Concurso 2800'), findsOneWidget);
    expect(find.text('1º sorteio'), findsOneWidget);
    expect(find.text('2º sorteio'), findsOneWidget);
    expect(find.text('48'), findsOneWidget);
    expect(find.text('Rateio (1º sorteio)'), findsOneWidget);
    expect(find.text('Rateio (2º sorteio)'), findsOneWidget);
    expect(find.text(BrlFormatter.formatCurrency(100000.0)), findsOneWidget);
  });

  testWidgets('QuickCheckSheet permite trocar modalidade e simular Quina',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await ticketRepository.saveTicket(
      Ticket(
        id: 't-quina',
        gameType: LotteryGameType.quina,
        title: 'Bilhete Quina',
        startContest: 6500,
        games: [
          TicketGame(
            id: 'g-quina',
            gameType: LotteryGameType.quina,
            numbers: const [5, 10, 15, 20, 25],
          ),
        ],
        amountPaid: 3.0,
        createdAt: DateTime(2025, 4, 10),
      ),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('quick_check_lottery_filter')),
        matching: find.text('Quina'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('80'), findsOneWidget);

    for (final ball in ['05', '10', '15', '20', '25']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Bilhete Quina'), findsOneWidget);
    expect(find.text('Quina (5)'), findsOneWidget);
  });

  testWidgets(
      'LatestDrawCard vazio em largura estreita (< 520px) exibe LotteryModalityBadge',
      (tester) async {
    tester.view.physicalSize = const Size(380, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: LatestDrawCard(
            draw: null,
            gameType: LotteryGameType.lotofacil,
            isSyncing: false,
            onSync: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nenhum concurso salvo ainda'), findsOneWidget);
    expect(find.byType(LotteryModalityBadge), findsOneWidget);
    expect(find.text('Lotofácil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'LatestTicketsSummarySection calcula melhor acerto pelo 2º sorteio e soma faixas via totalCountsByHit',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    final duplaDraw = DrawResult(
      contestNumber: 2800,
      gameType: LotteryGameType.duplaSena,
      numbers: const [30, 31, 32, 33, 34, 35],
      secondaryNumbers: const [1, 2, 3, 4, 5, 6],
      source: DrawSource.api,
      prizeTiers: const [
        PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 400000.0),
      ],
      secondaryPrizeTiers: const [
        PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 80000.0),
      ],
    );

    final ticket = Ticket(
      id: 't-dupla-2nd',
      gameType: LotteryGameType.duplaSena,
      title: 'Bilhete Dupla 2º Sorteio',
      startContest: 2800,
      games: [
        TicketGame(
          id: 'g-d1',
          gameType: LotteryGameType.duplaSena,
          numbers: const [1, 2, 3, 4, 5, 6],
        ),
      ],
      amountPaid: 3.0,
      createdAt: DateTime(2025, 4, 10),
    );

    final checkResult = const CheckTicketUseCase().checkTicketAgainstDraw(
      ticket: ticket,
      draw: duplaDraw,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: LatestTicketsSummarySection(
            latestDraw: duplaDraw,
            hasAnyLatestDraw: true,
            results: [checkResult],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LotteryModalityBadge), findsOneWidget);
    expect(find.textContaining('Melhor acerto: 6'), findsOneWidget);
    expect(find.text('1x Sena'), findsOneWidget);
    expect(find.text(BrlFormatter.formatCurrency(80000.0)), findsOneWidget);
  });

  testWidgets(
      'QuickCheckSheet salva manual provisório Dupla Sena com 2º volante e rateio dinâmico',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('quick_check_lottery_filter')),
        matching: find.text('Dupla Sena'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar como Manual / Provisório'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('quick_check_secondary_volante')),
      findsOneWidget,
    );

    for (final ball in ['01', '02', '03', '04', '05', '06']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      ).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    for (final ball in ['10', '20', '30', '40', '45', '50']) {
      final target = find.descendant(
        of: find.byKey(const Key('quick_check_secondary_volante')),
        matching: find.text(ball),
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    await tester.ensureVisible(find.byKey(const Key('optional_prize_tile')));
    await tester.tap(find.byKey(const Key('optional_prize_tile')));
    await tester.pumpAndSettle();

    final tier1Field = find.byKey(const Key('manual_tier_1_prize_field'));
    await tester.ensureVisible(tier1Field);
    await tester.enterText(tier1Field, '250000,00');

    await tester.ensureVisible(find.byKey(const Key('save_manual_button')));
    await tester.tap(find.byKey(const Key('save_manual_button')));
    await tester.pumpAndSettle();

    final saved = await drawRepository.getDraw(
      1,
      gameType: LotteryGameType.duplaSena,
    );
    expect(saved, isNotNull);
    expect(saved!.numbers, [1, 2, 3, 4, 5, 6]);
    expect(saved.secondaryNumbers, [10, 20, 30, 40, 45, 50]);
    expect(saved.effectivePrizeTiers.first.prize, 250000.0);
  });

  testWidgets('QuickCheckSheet rejeita moeda invalida no rateio opcional',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salvar como Manual / Provisório'));
    await tester.pumpAndSettle();

    for (final ball in ['01', '02', '03', '04', '05', '06']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      ).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    await tester.ensureVisible(find.byKey(const Key('optional_prize_tile')));
    await tester.tap(find.byKey(const Key('optional_prize_tile')));
    await tester.pumpAndSettle();

    final quadraField = find.byKey(const Key('manual_quadra_prize_field'));
    await tester.ensureVisible(quadraField);
    await tester.enterText(quadraField, '150abc');

    await tester.ensureVisible(find.byKey(const Key('save_manual_button')));
    await tester.tap(find.byKey(const Key('save_manual_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('Verifique os valores opcionais de rateio.'),
      findsOneWidget,
    );
    expect(
      await drawRepository.getDraw(1, gameType: LotteryGameType.megaSena),
      isNull,
    );
  });

  testWidgets(
      'QuickCheckSheet Dupla Sena exibe mensagem quando 2o sorteio esta parcial na simulacao',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('quick_check_lottery_filter')),
        matching: find.text('Dupla Sena'),
      ),
    );
    await tester.pumpAndSettle();

    for (final ball in ['01', '02', '03', '04', '05', '06']) {
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      ).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    for (final ball in ['10', '20']) {
      final target = find.descendant(
        of: find.byKey(const Key('quick_check_secondary_volante')),
        matching: find.text(ball),
      );
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    await tester.pumpAndSettle();

    expect(
      find.textContaining('2º sorteio (ou limpe a seleção)'),
      findsOneWidget,
    );
    expect(
      find.text('Resultado da simulação (não salvo)'),
      findsNothing,
    );
  });

  testWidgets(
      'Lotomania 0 acertos premiado ao lado de jogo nao premiado em LatestTicketsSummarySection e QuickCheckSheet',
      (tester) async {
    await setUpHarness(
      MockClient((_) async => _jsonResponse({}, statusCode: 500)),
    );

    final lotomaniaDraw = DrawResult(
      contestNumber: 2700,
      gameType: LotteryGameType.lotomania,
      numbers: List.generate(20, (i) => i),
      source: DrawSource.api,
      prizeTiers: const [
        PrizeTierResult(
          tier: 1,
          hitCount: 20,
          label: '20 acertos',
          prize: 5000000.0,
        ),
        PrizeTierResult(
          tier: 7,
          hitCount: 0,
          label: '0 acertos',
          prize: 150000.0,
        ),
      ],
    );

    final ticket = Ticket(
      id: 't-lotomania-0',
      gameType: LotteryGameType.lotomania,
      title: 'Bilhete Lotomania 0 Acertos',
      startContest: 2700,
      games: [
        TicketGame(
          id: 'g-lm1',
          gameType: LotteryGameType.lotomania,
          numbers: List.generate(50, (i) => i + 20),
        ),
        TicketGame(
          id: 'g-lm2',
          gameType: LotteryGameType.lotomania,
          numbers: [
            ...List.generate(5, (i) => i),
            ...List.generate(45, (i) => i + 50),
          ],
        ),
      ],
      amountPaid: 3.0,
      createdAt: DateTime(2025, 4, 10),
    );

    final checkResult = const CheckTicketUseCase().checkTicketAgainstDraw(
      ticket: ticket,
      draw: lotomaniaDraw,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: LatestTicketsSummarySection(
            latestDraw: lotomaniaDraw,
            hasAnyLatestDraw: true,
            results: [checkResult],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Premiado'), findsOneWidget);
    expect(find.textContaining('Melhor acerto: 0'), findsOneWidget);
    expect(find.text('1x 0 acertos'), findsOneWidget);

    await ticketRepository.saveTicket(ticket);

    await tester.pumpWidget(buildApp(viewModel));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('quick_check_button')));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('quick_check_lottery_filter')),
        matching: find.text('Lotomania'),
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 20; i++) {
      final ball = i.toString().padLeft(2, '0');
      final target = find.descendant(
        of: find.byType(QuickCheckSheet),
        matching: find.text(ball),
      ).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
    }

    await tester.pumpAndSettle();

    expect(find.text('0 acertos'), findsOneWidget);
    expect(find.text('5 acerto(s)'), findsNothing);
  });
}
