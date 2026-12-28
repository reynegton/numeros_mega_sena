import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/favorite_game_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/domain/models/favorite_game.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/prize_calculator.dart';

void main() {
  late AppDatabase db;
  late TicketRepository ticketRepository;
  late FavoriteGameRepository favoriteRepository;
  late SettingsRepository settingsRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    ticketRepository = TicketRepository(db);
    favoriteRepository = FavoriteGameRepository(db);
    settingsRepository = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('TicketRepository', () {
    test('salva, consulta, ordena por createdAt DESC e preserva sortOrder dos jogos', () async {
      final older = Ticket(
        id: 't1',
        title: 'Bilhete antigo',
        startContest: 2800,
        contestCount: 2,
        games: [
          TicketGame(id: 'g1', numbers: [10, 2, 3, 4, 5, 6], label: 'Jogo A'),
          TicketGame(id: 'g2', numbers: [7, 8, 9, 10, 11, 12], label: 'Jogo B'),
        ],
        isBolao: true,
        totalShares: 4,
        myShares: 1,
        amountPaid: 12.0,
        createdAt: DateTime.utc(2025, 1, 1, 10),
        notes: 'Bolão do trabalho',
      );
      final newer = Ticket(
        id: 't2',
        title: 'Bilhete novo',
        startContest: 2801,
        games: [
          TicketGame(id: 'g3', numbers: [1, 11, 21, 31, 41, 51]),
        ],
        amountPaid: 6.0,
        createdAt: DateTime.utc(2025, 1, 2, 10),
      );

      await ticketRepository.saveTicket(older);
      await ticketRepository.saveTicket(newer);

      final all = await ticketRepository.getAllTickets();
      expect(all.map((t) => t.id), ['t2', 't1']);

      final fetched = await ticketRepository.getTicketById('t1');
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Bilhete antigo');
      expect(fetched.startContest, 2800);
      expect(fetched.contestCount, 2);
      expect(fetched.isBolao, isTrue);
      expect(fetched.totalShares, 4);
      expect(fetched.myShares, 1);
      expect(fetched.amountPaid, 12.0);
      expect(fetched.notes, 'Bolão do trabalho');
      expect(fetched.games.map((g) => g.id), ['g1', 'g2']);
      expect(fetched.games.first.numbers, [2, 3, 4, 5, 6, 10]);
      expect(fetched.games.first.label, 'Jogo A');
      expect(fetched.games.last.label, 'Jogo B');

      expect(await ticketRepository.getTicketById('inexistente'), isNull);
    });

    test('atualiza jogos de um bilhete existente removendo os antigos e mantendo nova ordem', () async {
      final original = Ticket(
        id: 't1',
        title: 'Original',
        startContest: 2800,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6], label: 'Primeiro'),
          TicketGame(id: 'g2', numbers: [7, 8, 9, 10, 11, 12], label: 'Segundo'),
        ],
        amountPaid: 12.0,
        createdAt: DateTime.utc(2025, 1, 1),
      );

      await ticketRepository.saveTicket(original);

      final updated = Ticket(
        id: 't1',
        title: 'Atualizado',
        startContest: 2805,
        games: [
          TicketGame(id: 'g3', numbers: [20, 21, 22, 23, 24, 25], label: 'Novo 1'),
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6, 7], label: 'Mantido'),
        ],
        amountPaid: 54.0,
        createdAt: DateTime.utc(2025, 1, 1),
      );

      await ticketRepository.saveTicket(updated);

      final fetched = await ticketRepository.getTicketById('t1');
      expect(fetched, isNotNull);
      expect(fetched!.title, 'Atualizado');
      expect(fetched.startContest, 2805);
      expect(fetched.amountPaid, 54.0);
      expect(fetched.games.map((g) => g.id), ['g3', 'g1']);
      expect(fetched.games[0].label, 'Novo 1');
      expect(fetched.games[1].numbers, [1, 2, 3, 4, 5, 6, 7]);
    });

    test('deleteTicket remove bilhete e jogos em cascata', () async {
      final ticket = Ticket(
        id: 't1',
        startContest: 2800,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: DateTime.utc(2025, 1, 1),
      );

      await ticketRepository.saveTicket(ticket);
      await ticketRepository.deleteTicket('t1');

      expect(await ticketRepository.getAllTickets(), isEmpty);
      expect(await db.select(db.ticketGamesTable).get(), isEmpty);
    });

    test('watchAllTickets emite atualizações reativas', () async {
      final events = <List<Ticket>>[];
      final sub = ticketRepository.watchAllTickets().listen(events.add);

      await pumpEventQueue();
      expect(events.last, isEmpty);

      final ticket = Ticket(
        id: 't1',
        startContest: 2800,
        games: [TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6])],
        amountPaid: 6.0,
        createdAt: DateTime.utc(2025, 1, 1),
      );
      await ticketRepository.saveTicket(ticket);
      await pumpEventQueue();
      expect(events.last.map((t) => t.id), ['t1']);

      await ticketRepository.deleteTicket('t1');
      await pumpEventQueue();
      expect(events.last, isEmpty);

      await sub.cancel();
    });

    test('replaceAllTickets substitui todos os bilhetes em transação', () async {
      await ticketRepository.saveTicket(
        Ticket(
          id: 'old',
          startContest: 2790,
          games: [TicketGame(id: 'g-old', numbers: [1, 2, 3, 4, 5, 6])],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2024, 12, 1),
        ),
      );

      final restored = [
        Ticket(
          id: 'r1',
          startContest: 2800,
          games: [TicketGame(id: 'gr1', numbers: [1, 2, 3, 4, 5, 6])],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2025, 1, 1),
        ),
        Ticket(
          id: 'r2',
          startContest: 2801,
          games: [
            TicketGame(id: 'gr2', numbers: [10, 11, 12, 13, 14, 15]),
            TicketGame(id: 'gr3', numbers: [20, 21, 22, 23, 24, 25]),
          ],
          amountPaid: 12.0,
          createdAt: DateTime.utc(2025, 1, 2),
        ),
      ];

      await ticketRepository.replaceAllTickets(restored);

      final all = await ticketRepository.getAllTickets();
      expect(all.map((t) => t.id), ['r2', 'r1']);
      expect(all.first.games.map((g) => g.id), ['gr2', 'gr3']);
    });
  });

  group('FavoriteGameRepository', () {
    test('salva, atualiza, deleta e ordena por createdAt DESC', () async {
      final f1 = FavoriteGame(
        id: 'f1',
        name: 'Antigo',
        numbers: [6, 5, 4, 3, 2, 1],
        createdAt: DateTime.utc(2025, 1, 1),
        notes: 'Nota 1',
      );
      final f2 = FavoriteGame(
        id: 'f2',
        name: 'Novo',
        numbers: [10, 20, 30, 40, 50, 60],
        createdAt: DateTime.utc(2025, 1, 2),
      );

      await favoriteRepository.saveFavorite(f1);
      await favoriteRepository.saveFavorite(f2);

      final all = await favoriteRepository.getAllFavorites();
      expect(all.map((f) => f.id), ['f2', 'f1']);
      expect(all.last.numbers, [1, 2, 3, 4, 5, 6]);
      expect(all.last.notes, 'Nota 1');

      await favoriteRepository.saveFavorite(
        FavoriteGame(
          id: 'f1',
          name: 'Antigo editado',
          numbers: [1, 2, 3, 4, 5, 7],
          createdAt: DateTime.utc(2025, 1, 1),
        ),
      );

      final updated = await favoriteRepository.getAllFavorites();
      expect(updated.last.name, 'Antigo editado');
      expect(updated.last.numbers, [1, 2, 3, 4, 5, 7]);

      await favoriteRepository.deleteFavorite('f2');
      expect(
        (await favoriteRepository.getAllFavorites()).map((f) => f.id),
        ['f1'],
      );
    });

    test('watchAllFavorites emite atualizações reativas', () async {
      final events = <List<FavoriteGame>>[];
      final sub = favoriteRepository.watchAllFavorites().listen(events.add);

      await pumpEventQueue();
      expect(events.last, isEmpty);

      await favoriteRepository.saveFavorite(
        FavoriteGame(
          id: 'f1',
          name: 'Trevo',
          numbers: [1, 2, 3, 4, 5, 6],
          createdAt: DateTime.utc(2025, 1, 1),
        ),
      );
      await pumpEventQueue();
      expect(events.last.map((f) => f.id), ['f1']);

      await sub.cancel();
    });

    test('replaceAllFavorites substitui todos os favoritos em transação', () async {
      await favoriteRepository.saveFavorite(
        FavoriteGame(
          id: 'old',
          name: 'Velho',
          numbers: [1, 2, 3, 4, 5, 6],
          createdAt: DateTime.utc(2024, 12, 1),
        ),
      );

      await favoriteRepository.replaceAllFavorites([
        FavoriteGame(
          id: 'n1',
          name: 'Novo 1',
          numbers: [1, 2, 3, 4, 5, 6],
          createdAt: DateTime.utc(2025, 1, 1),
        ),
        FavoriteGame(
          id: 'n2',
          name: 'Novo 2',
          numbers: [10, 11, 12, 13, 14, 15],
          createdAt: DateTime.utc(2025, 1, 3),
        ),
      ]);

      final all = await favoriteRepository.getAllFavorites();
      expect(all.map((f) => f.id), ['n2', 'n1']);
    });
  });

  group('SettingsRepository', () {
    test('retorna valores padrão quando ainda não há configurações salvas', () async {
      expect(
        await settingsRepository.getSimpleBetPrice(),
        PrizeCalculator.defaultSimpleBetPrice,
      );
      expect(await settingsRepository.getThemeMode(), 'system');
      expect(await settingsRepository.getAllSettings(), isEmpty);
    });

    test('persiste, observa e valida simple_bet_price e theme_mode', () async {
      final priceEvents = <double>[];
      final themeEvents = <String>[];

      final priceSub =
          settingsRepository.watchSimpleBetPrice().listen(priceEvents.add);
      final themeSub =
          settingsRepository.watchThemeMode().listen(themeEvents.add);

      await pumpEventQueue();
      expect(priceEvents.last, 6.0);
      expect(themeEvents.last, 'system');

      await settingsRepository.setSimpleBetPrice(7.5);
      await settingsRepository.setThemeMode('dark');
      await pumpEventQueue();

      expect(await settingsRepository.getSimpleBetPrice(), 7.5);
      expect(await settingsRepository.getThemeMode(), 'dark');
      expect(priceEvents.last, 7.5);
      expect(themeEvents.last, 'dark');

      expect(
        () => settingsRepository.setSimpleBetPrice(-1),
        throwsArgumentError,
      );
      expect(
        () => settingsRepository.setSimpleBetPrice(double.nan),
        throwsArgumentError,
      );
      expect(
        () => settingsRepository.setThemeMode('amoled'),
        throwsArgumentError,
      );

      await priceSub.cancel();
      await themeSub.cancel();
    });

    test('getAllSettings e restoreSettings substituem as chaves em transação', () async {
      await settingsRepository.setSimpleBetPrice(5.0);
      await settingsRepository.setThemeMode('light');

      expect(await settingsRepository.getAllSettings(), {
        SettingsRepository.simpleBetPriceKey: '5.0',
        SettingsRepository.themeModeKey: 'light',
      });

      await settingsRepository.restoreSettings({
        SettingsRepository.simpleBetPriceKey: '8.25',
        SettingsRepository.themeModeKey: 'dark',
        'custom_key': 'custom_value',
      });

      expect(await settingsRepository.getSimpleBetPrice(), 8.25);
      expect(await settingsRepository.getThemeMode(), 'dark');
      expect(await settingsRepository.getAllSettings(), {
        SettingsRepository.simpleBetPriceKey: '8.25',
        SettingsRepository.themeModeKey: 'dark',
        'custom_key': 'custom_value',
      });
    });
  });
}
