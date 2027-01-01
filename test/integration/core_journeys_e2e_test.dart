import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/ui/core/formatters/brl_formatter.dart';

import 'e2e_test_harness.dart';

void main() {
  const desktopSize = Size(1280, 900);

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = desktopSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    int maxPumps = 25,
  }) async {
    for (var i = 0; i < maxPumps; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (finder.evaluate().isNotEmpty) {
        return;
      }
    }
    await tester.pumpAndSettle();
  }

  Future<void> navigateToDestination(
    WidgetTester tester,
    String label,
  ) async {
    final destination = find.descendant(
      of: find.byType(NavigationDrawer),
      matching: find.text(label),
    );
    expect(destination, findsOneWidget);
    await tester.tap(destination);
    await tester.pumpAndSettle();
  }

  Future<void> createTicketViaUi(
    WidgetTester tester, {
    required String lotteryShortLabel,
    required String title,
    required String startContest,
    required String bulkNumbers,
    required String amountPaid,
  }) async {
    final newTicketButton = find.widgetWithText(FilledButton, 'Novo Bilhete');
    await pumpUntilFound(tester, newTicketButton);
    await tester.tap(newTicketButton.first);
    await tester.pumpAndSettle();

    final formLotteryFilter = find.byKey(
      const Key('ticket_form_lottery_filter'),
    );
    expect(formLotteryFilter, findsOneWidget);
    await tester.tap(
      find.descendant(
        of: formLotteryFilter,
        matching: find.text(lotteryShortLabel),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título (opcional)'),
      title,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Concurso inicial'),
      startContest,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Valor pago (R\$)'),
      amountPaid,
    );

    final quickEntryTab = find.text('Entrada Rápida');
    await tester.ensureVisible(quickEntryTab);
    await tester.tap(quickEntryTab);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Cole seus jogos (um por linha)'),
      bulkNumbers,
    );
    await tester.pumpAndSettle();

    final addValidGamesButton = find.textContaining('Adicionar jogos válidos (');
    await tester.ensureVisible(addValidGamesButton);
    await tester.tap(addValidGamesButton);
    await tester.pumpAndSettle();

    final saveButton = find.widgetWithText(FilledButton, 'Salvar');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
  }

  group('Core Journeys E2E', () {
    testWidgets(
      'multi-lottery ticket creation, persistence, and active lottery switching',
      (tester) async {
        configureViewport(tester);
        final harness = E2eTestHarness();
        try {
          await tester.pumpWidget(harness.buildApp());
          await tester.pumpAndSettle();

          await navigateToDestination(tester, 'Bilhetes');

          await createTicketViaUi(
            tester,
            lotteryShortLabel: LotteryGameType.megaSena.spec.shortName,
            title: 'Bilhete Mega E2E',
            startContest: '2850',
            bulkNumbers: '01 05 12 23 02 03',
            amountPaid: '10,00',
          );

          await createTicketViaUi(
            tester,
            lotteryShortLabel: LotteryGameType.lotofacil.spec.shortName,
            title: 'Bilhete Loto E2E',
            startContest: '3360',
            bulkNumbers: '01 02 03 04 05 06 07 08 09 10 11 12 13 14 15',
            amountPaid: '5,00',
          );

          expect(find.text('Bilhete Mega E2E'), findsOneWidget);
          expect(find.text('Bilhete Loto E2E'), findsOneWidget);

          final filterBar = find.byKey(const Key('tickets_lottery_filter'));
          await tester.tap(
            find.descendant(
              of: filterBar,
              matching: find.text(LotteryGameType.megaSena.spec.displayName),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Bilhete Mega E2E'), findsOneWidget);
          expect(find.text('Bilhete Loto E2E'), findsNothing);

          await tester.tap(
            find.descendant(
              of: filterBar,
              matching: find.text(LotteryGameType.lotofacil.spec.displayName),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Bilhete Mega E2E'), findsNothing);
          expect(find.text('Bilhete Loto E2E'), findsOneWidget);

          await tester.tap(
            find.descendant(of: filterBar, matching: find.text('Todas')),
          );
          await tester.pumpAndSettle();
          expect(find.text('Bilhete Mega E2E'), findsOneWidget);
          expect(find.text('Bilhete Loto E2E'), findsOneWidget);

          final storedTickets = await harness.db
              .select(harness.db.ticketsTable)
              .get();
          expect(storedTickets, hasLength(2));
          expect(
            storedTickets.map((t) => t.title),
            containsAll(['Bilhete Mega E2E', 'Bilhete Loto E2E']),
          );
        } finally {
          await harness.dispose(tester);
        }
      },
    );

    testWidgets(
      'draw sync via MockClient, automatic ticket checking, and financial balance',
      (tester) async {
        configureViewport(tester);
        final harness = E2eTestHarness();
        try {
          await tester.pumpWidget(harness.buildApp());
          await tester.pumpAndSettle();

          // 1. Cadastra dois bilhetes (Mega-Sena e Lotofácil).
          await navigateToDestination(tester, 'Bilhetes');

          // 4 acertos no concurso 2850 (01, 05, 12, 23, 34, 58) => Quadra = R$ 950,00.
          await createTicketViaUi(
            tester,
            lotteryShortLabel: LotteryGameType.megaSena.spec.shortName,
            title: 'Bilhete Mega Premiado',
            startContest: '2850',
            bulkNumbers: '01 05 12 23 02 03',
            amountPaid: '10,00',
          );

          // Bilhete Lotofácil sem sorteio sincronizado (permanece aguardando sorteio).
          await createTicketViaUi(
            tester,
            lotteryShortLabel: LotteryGameType.lotofacil.spec.shortName,
            title: 'Bilhete Loto Pendente',
            startContest: '3360',
            bulkNumbers: '01 02 03 04 05 06 07 08 09 10 11 12 13 14 15',
            amountPaid: '5,00',
          );

          expect(find.text('Aguardando sorteio'), findsNWidgets(2));

          // 2. Sincroniza o último sorteio da Mega-Sena (2850) via MockClient.
          await navigateToDestination(tester, 'Sorteios');
          final syncButton = find.widgetWithText(
            FilledButton,
            'Sincronizar último',
          );
          expect(syncButton, findsOneWidget);
          await tester.tap(syncButton);
          await tester.pumpAndSettle();

          final storedDraws = await harness.db
              .select(harness.db.drawsTable)
              .get();
          expect(storedDraws.map((d) => d.contestNumber), contains(2850));

          // 3. Volta para Bilhetes e confirma conferência automática com prêmio.
          await navigateToDestination(tester, 'Bilhetes');
          final expectedPrizeLabel =
              'Premiado: ${BrlFormatter.formatCurrency(950.0)}';
          await pumpUntilFound(tester, find.text(expectedPrizeLabel));
          expect(find.text(expectedPrizeLabel), findsOneWidget);
          expect(find.text('Aguardando sorteio'), findsOneWidget);

          // 4. Navega para /financeiro e valida investido, ganho e saldo líquido.
          await navigateToDestination(tester, 'Financeiro');
          final expectedInvested = BrlFormatter.formatCurrency(15.0);
          final expectedWon = BrlFormatter.formatCurrency(950.0);
          final expectedNet = BrlFormatter.formatCurrency(935.0);

          expect(find.text('Total Investido'), findsOneWidget);
          expect(find.text(expectedInvested), findsOneWidget);
          expect(find.text('Total Ganho (minhas cotas)'), findsOneWidget);
          expect(find.text(expectedWon), findsWidgets);
          expect(find.text('Saldo Líquido'), findsOneWidget);
          expect(find.text(expectedNet), findsOneWidget);
        } finally {
          await harness.dispose(tester);
        }
      },
    );
  });
}
