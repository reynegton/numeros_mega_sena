import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';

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
    int maxPumps = 30,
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

  group('Secondary Journeys E2E', () {
    testWidgets(
      'backup v2 export and restore in /configuracoes',
      (tester) async {
        configureViewport(tester);
        final harness = E2eTestHarness();
        try {
          final ticketRepo = TicketRepository(harness.db);
          final favoriteRepo = FavoriteGameRepository(harness.db);

          await ticketRepo.saveTicket(
            Ticket(
              id: 'ticket-backup-1',
              gameType: LotteryGameType.megaSena,
              title: 'Bilhete Backup E2E',
              games: [
                TicketGame(
                  id: 'game-backup-1',
                  numbers: const [1, 5, 12, 23, 34, 58],
                ),
              ],
              startContest: 2850,
              amountPaid: 5.0,
              createdAt: DateTime.utc(2025, 4, 10),
            ),
          );
          await favoriteRepo.saveFavorite(
            FavoriteGame(
              id: 'fav-backup-1',
              gameType: LotteryGameType.lotofacil,
              name: 'Favorito Backup E2E',
              numbers: const [
                1,
                2,
                3,
                4,
                5,
                6,
                7,
                8,
                9,
                10,
                11,
                12,
                13,
                14,
                15,
              ],
              createdAt: DateTime.utc(2025, 4, 10),
            ),
          );

          await tester.pumpWidget(harness.buildApp());
          await tester.pumpAndSettle();

          await navigateToDestination(tester, 'Configurações');

          final exportButton = find.widgetWithText(
            FilledButton,
            'Exportar backup (.json)',
          );
          await tester.ensureVisible(exportButton);
          await tester.tap(exportButton);
          await tester.pumpAndSettle();

          final exportedJson = harness.filePickerService.savedContent;
          expect(exportedJson, isNotNull);
          final decoded = jsonDecode(exportedJson!) as Map<String, dynamic>;
          expect(decoded['schemaVersion'], 2);
          expect(exportedJson, contains('Bilhete Backup E2E'));
          expect(exportedJson, contains('Favorito Backup E2E'));

          // Remove os dados do banco para validar a restauração real.
          await ticketRepo.deleteTicket('ticket-backup-1');
          await favoriteRepo.deleteFavorite('fav-backup-1');
          expect(
            await harness.db.select(harness.db.ticketsTable).get(),
            isEmpty,
          );
          expect(
            await harness.db.select(harness.db.favoriteGamesTable).get(),
            isEmpty,
          );

          harness.filePickerService.nextPickContent = exportedJson;

          final restoreButton = find.widgetWithText(
            OutlinedButton,
            'Restaurar backup (.json)',
          );
          await tester.ensureVisible(restoreButton);
          await tester.tap(restoreButton);
          await tester.pumpAndSettle();

          final restoredTickets = await harness.db
              .select(harness.db.ticketsTable)
              .get();
          final restoredFavorites = await harness.db
              .select(harness.db.favoriteGamesTable)
              .get();
          expect(restoredTickets, hasLength(1));
          expect(restoredTickets.first.title, 'Bilhete Backup E2E');
          expect(restoredFavorites, hasLength(1));
          expect(restoredFavorites.first.name, 'Favorito Backup E2E');

          await navigateToDestination(tester, 'Bilhetes');
          await pumpUntilFound(tester, find.text('Bilhete Backup E2E'));
          expect(find.text('Bilhete Backup E2E'), findsOneWidget);

          await navigateToDestination(tester, 'Favoritos');
          await pumpUntilFound(tester, find.text('Favorito Backup E2E'));
          expect(find.text('Favorito Backup E2E'), findsOneWidget);
        } finally {
          await harness.dispose(tester);
        }
      },
    );

    testWidgets(
      'favorite to history flow (/favoritos -> /historico)',
      (tester) async {
        configureViewport(tester);
        final harness = E2eTestHarness();
        try {
          const lotofacilNumbers = [
            1,
            2,
            4,
            5,
            7,
            9,
            10,
            12,
            14,
            15,
            18,
            20,
            21,
            23,
            25,
          ];

          final drawRepo = DrawRepository(
            db: harness.db,
            apiService: harness.apiService,
          );
          final favoriteRepo = FavoriteGameRepository(harness.db);

          await drawRepo.saveManualDraw(
            DrawResult(
              gameType: LotteryGameType.lotofacil,
              contestNumber: 3360,
              drawDate: DateTime.utc(2025, 4, 10),
              numbers: lotofacilNumbers,
              accumulated: false,
              source: DrawSource.manual,
            ),
          );
          await favoriteRepo.saveFavorite(
            FavoriteGame(
              id: 'fav-history-1',
              gameType: LotteryGameType.lotofacil,
              name: 'Favorito Loto Historico',
              numbers: lotofacilNumbers,
              createdAt: DateTime.utc(2025, 4, 10),
            ),
          );

          await tester.pumpWidget(harness.buildApp());
          await tester.pumpAndSettle();

          await navigateToDestination(tester, 'Favoritos');
          await pumpUntilFound(tester, find.text('Favorito Loto Historico'));
          expect(find.text('Favorito Loto Historico'), findsOneWidget);

          final testInHistoryButton = find.widgetWithText(
            OutlinedButton,
            'Testar no histórico',
          );
          expect(testInHistoryButton, findsOneWidget);
          await tester.ensureVisible(testInHistoryButton);
          await tester.tap(testInHistoryButton);
          await tester.pumpAndSettle();

          expect(find.text('Conferência Histórica'), findsOneWidget);
          await pumpUntilFound(tester, find.text('Concursos premiados (1)'));
          expect(find.text('Concursos premiados (1)'), findsOneWidget);
        } finally {
          await harness.dispose(tester);
        }
      },
    );

    testWidgets(
      'android update flow shows available release in /configuracoes',
      (tester) async {
        configureViewport(tester);
        final harness = E2eTestHarness(
          androidPlatform: E2eFakeAndroidUpdatePlatform(
            isAndroid: true,
            currentVersion: '2.0.2',
            currentVersionCode: 202,
          ),
          updateClient: createDefaultE2eUpdateMockClient(
            releaseJson: mockGitHubReleaseJson(
              tagName: 'v2.1.0',
              name: 'Release 2.1.0',
              body: 'Novidades da versao 2.1.0',
              apkName: 'loteria-2.1.0-release.apk',
              apkDownloadUrl: 'https://example.com/loteria-2.1.0-release.apk',
            ),
          ),
        );
        try {
          await tester.pumpWidget(
            harness.buildApp(autoCheckUpdatesOnStart: true),
          );
          await tester.pumpAndSettle();

          await navigateToDestination(tester, 'Configurações');
          await pumpUntilFound(
            tester,
            find.text('Nova versão disponível: v2.1.0'),
          );

          expect(find.text('Versão atual: v2.0.2'), findsOneWidget);
          expect(find.text('Nova versão disponível: v2.1.0'), findsOneWidget);
          expect(find.text('Novidades da versao 2.1.0'), findsOneWidget);
          expect(
            find.widgetWithText(FilledButton, 'Baixar e instalar atualização'),
            findsOneWidget,
          );
        } finally {
          await harness.dispose(tester);
        }
      },
    );
  });
}
