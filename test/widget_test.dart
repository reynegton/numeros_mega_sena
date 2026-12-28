import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/app.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';

LotteryApiService _createMockApiService() {
  final client = MockClient((request) async {
    return http.Response(
      jsonEncode({
        'numero': 2850,
        'dataApuracao': '10/04/2025',
        'listaDezenas': ['01', '05', '12', '23', '34', '58'],
        'dezenasSorteadasOrdemSorteio': ['58', '12', '01', '34', '05', '23'],
        'acumulado': false,
        'listaRateioPremio': [
          {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': 15000000.0},
          {'faixa': 2, 'numeroDeGanhadores': 40, 'valorPremio': 45000.0},
          {'faixa': 3, 'numeroDeGanhadores': 3100, 'valorPremio': 950.0},
        ],
        'numeroConcursoProximo': 2851,
        'dataProximoConcurso': '12/04/2025',
        'valorEstimadoProximoConcurso': 38000000.0,
        'valorAcumuladoProximoConcurso': 0.0,
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  return LotteryApiService(client: client);
}

Future<void> _pumpDestinations(WidgetTester tester, Finder navFinder) async {
  const labels = [
    'Bilhetes',
    'Favoritos',
    'Sorteios',
    'Histórico',
    'Financeiro',
    'Início',
  ];

  for (final label in labels) {
    final target = find.descendant(of: navFinder, matching: find.text(label));
    expect(target, findsOneWidget, reason: 'Destino "$label" deve existir na navegação');
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Sem exceções ao abrir "$label"');
  }
}

void main() {
  testWidgets(
    'mobile 400x800 exibe 4 abas na NavigationBar e drawer Mais com demais telas',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final apiService = _createMockApiService();

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      try {
        await tester.pumpWidget(
          MegaSenaApp(database: db, apiService: apiService),
        );
        await tester.pumpAndSettle();

        final bar = find.byType(NavigationBar);
        expect(bar, findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
        expect(
          find.descendant(of: bar, matching: find.byType(NavigationDestination)),
          findsNWidgets(4),
        );
        for (final label in ['Início', 'Bilhetes', 'Sorteios', 'Mais']) {
          expect(find.descendant(of: bar, matching: find.text(label)), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        for (final label in ['Bilhetes', 'Sorteios']) {
          await tester.tap(find.descendant(of: bar, matching: find.text(label)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        for (final label in ['Favoritos', 'Histórico', 'Financeiro']) {
          await tester.tap(find.descendant(of: bar, matching: find.text('Mais')));
          await tester.pumpAndSettle();
          final drawer = find.byType(NavigationDrawer);
          expect(drawer, findsOneWidget);
          final target = find.descendant(of: drawer, matching: find.text(label));
          expect(target, findsOneWidget);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(find.byType(NavigationDrawer), findsNothing);
          expect(tester.takeException(), isNull);
          expect(tester.widget<NavigationBar>(bar).selectedIndex, 3);
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
    },
  );

  testWidgets(
    'desktop 1200x800 inicia expandido, navega pelas 6 telas e recolhe/expande',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final apiService = _createMockApiService();

      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      try {
        await tester.pumpWidget(
          MegaSenaApp(database: db, apiService: apiService),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NavigationDrawer), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byTooltip('Recolher menu'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pumpDestinations(tester, find.byType(NavigationDrawer));

        await tester.tap(find.byTooltip('Recolher menu'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationDrawer), findsNothing);
        expect(find.byTooltip('Expandir menu'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Expandir menu'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationDrawer), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
    },
  );

  testWidgets(
    'desktop janela baixa 900x480 inicia recolhido em NavigationRail sem overflow',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final apiService = _createMockApiService();

      tester.view.physicalSize = const Size(900, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      try {
        await tester.pumpWidget(
          MegaSenaApp(database: db, apiService: apiService),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationDrawer), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byTooltip('Expandir menu'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pumpDestinations(tester, find.byType(NavigationRail));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await db.close();
      }
    },
  );
}
