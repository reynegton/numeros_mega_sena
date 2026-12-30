import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('DrawsTable CRUD', () {
    test('inserts, reads, updates and deletes a draw', () async {
      final entry = DrawsTableCompanion.insert(
        contestNumber: 2800,
        numbersJson: '[4,12,23,35,48,59]',
        drawOrderJson: const Value('[23,4,59,12,48,35]'),
        drawDateIso: const Value('2026-12-01'),
        source: 'api',
        accumulated: const Value(false),
        senaPrize: const Value(12000000.5),
        quinaPrize: const Value(45000.25),
        quadraPrize: const Value(950.75),
        senaWinners: const Value(1),
        quinaWinners: const Value(50),
        quadraWinners: const Value(3200),
        nextContestNumber: const Value(2801),
        nextDrawDateIso: const Value('2026-12-03'),
        estimatedNextPrize: const Value(3500000.0),
        accumulatedNextPrize: const Value(0.0),
        updatedAtIso: '2026-12-01T21:00:00.000Z',
      );

      await db.into(db.drawsTable).insert(entry);

      final fetched = await (db.select(
        db.drawsTable,
      )..where((t) => t.contestNumber.equals(2800))).getSingle();

      expect(fetched.contestNumber, 2800);
      expect(fetched.numbersJson, '[4,12,23,35,48,59]');
      expect(fetched.drawOrderJson, '[23,4,59,12,48,35]');
      expect(fetched.source, 'api');
      expect(fetched.accumulated, false);
      expect(fetched.senaPrize, 12000000.5);
      expect(fetched.senaWinners, 1);

      await (db.update(
        db.drawsTable,
      )..where((t) => t.contestNumber.equals(2800))).write(
        const DrawsTableCompanion(
          source: Value('manual'),
          accumulated: Value(true),
          updatedAtIso: Value('2026-12-02T10:00:00.000Z'),
        ),
      );

      final updated = await (db.select(
        db.drawsTable,
      )..where((t) => t.contestNumber.equals(2800))).getSingle();
      expect(updated.source, 'manual');
      expect(updated.accumulated, true);
      expect(updated.updatedAtIso, '2026-12-02T10:00:00.000Z');

      final deletedCount = await (db.delete(
        db.drawsTable,
      )..where((t) => t.contestNumber.equals(2800))).go();
      expect(deletedCount, 1);

      final remaining = await db.select(db.drawsTable).get();
      expect(remaining, isEmpty);
    });
  });

  group('TicketsTable and TicketGamesTable CRUD + Cascade', () {
    test('inserts, reads, updates and deletes tickets and games', () async {
      await db
          .into(db.ticketsTable)
          .insert(
            TicketsTableCompanion.insert(
              id: 't1',
              title: const Value('Bolão da Firma'),
              startContest: 2800,
              contestCount: 2,
              isBolao: true,
              totalShares: 10,
              myShares: 2,
              amountPaid: 50.0,
              createdAtIso: '2026-12-01T12:00:00.000Z',
              notes: const Value('Pago via Pix'),
            ),
          );

      await db
          .into(db.ticketGamesTable)
          .insert(
            TicketGamesTableCompanion.insert(
              id: 'g1',
              ticketId: 't1',
              numbersJson: '[1,2,3,4,5,6]',
              label: const Value('Jogo A'),
              sortOrder: 0,
            ),
          );

      final ticket = await (db.select(
        db.ticketsTable,
      )..where((t) => t.id.equals('t1'))).getSingle();
      expect(ticket.title, 'Bolão da Firma');
      expect(ticket.isBolao, true);
      expect(ticket.totalShares, 10);
      expect(ticket.myShares, 2);

      await (db.update(db.ticketsTable)..where((t) => t.id.equals('t1'))).write(
        const TicketsTableCompanion(
          title: Value('Bolão Atualizado'),
          amountPaid: Value(60.0),
        ),
      );

      final updatedTicket = await (db.select(
        db.ticketsTable,
      )..where((t) => t.id.equals('t1'))).getSingle();
      expect(updatedTicket.title, 'Bolão Atualizado');
      expect(updatedTicket.amountPaid, 60.0);

      final game = await (db.select(
        db.ticketGamesTable,
      )..where((g) => g.id.equals('g1'))).getSingle();
      expect(game.ticketId, 't1');
      expect(game.numbersJson, '[1,2,3,4,5,6]');
      expect(game.label, 'Jogo A');

      await (db.update(
        db.ticketGamesTable,
      )..where((g) => g.id.equals('g1'))).write(
        const TicketGamesTableCompanion(
          label: Value('Jogo Principal'),
          sortOrder: Value(1),
        ),
      );

      final updatedGame = await (db.select(
        db.ticketGamesTable,
      )..where((g) => g.id.equals('g1'))).getSingle();
      expect(updatedGame.label, 'Jogo Principal');
      expect(updatedGame.sortOrder, 1);

      final deletedGames = await (db.delete(
        db.ticketGamesTable,
      )..where((g) => g.id.equals('g1'))).go();
      expect(deletedGames, 1);

      final deletedTickets = await (db.delete(
        db.ticketsTable,
      )..where((t) => t.id.equals('t1'))).go();
      expect(deletedTickets, 1);
    });

    test('deleting a ticket cascades to its ticket games', () async {
      await db
          .into(db.ticketsTable)
          .insert(
            TicketsTableCompanion.insert(
              id: 't-cascade',
              startContest: 2805,
              contestCount: 1,
              isBolao: false,
              totalShares: 1,
              myShares: 1,
              amountPaid: 5.0,
              createdAtIso: '2026-12-05T10:00:00.000Z',
            ),
          );

      await db.batch((batch) {
        batch.insertAll(db.ticketGamesTable, [
          TicketGamesTableCompanion.insert(
            id: 'gc1',
            ticketId: 't-cascade',
            numbersJson: '[5,10,15,20,25,30]',
            sortOrder: 0,
          ),
          TicketGamesTableCompanion.insert(
            id: 'gc2',
            ticketId: 't-cascade',
            numbersJson: '[6,12,18,24,30,36]',
            sortOrder: 1,
          ),
        ]);
      });

      final beforeDelete = await db.select(db.ticketGamesTable).get();
      expect(beforeDelete, hasLength(2));

      await (db.delete(
        db.ticketsTable,
      )..where((t) => t.id.equals('t-cascade'))).go();

      final afterDelete = await db.select(db.ticketGamesTable).get();
      expect(afterDelete, isEmpty);
    });
  });

  group('FavoriteGamesTable CRUD', () {
    test('inserts, reads, updates and deletes a favorite game', () async {
      await db
          .into(db.favoriteGamesTable)
          .insert(
            FavoriteGamesTableCompanion.insert(
              id: 'fav1',
              name: 'Aniversários',
              numbersJson: '[3,7,14,21,28,42]',
              createdAtIso: '2026-12-01T08:00:00.000Z',
              notes: const Value('Datas da família'),
            ),
          );

      final fav = await (db.select(
        db.favoriteGamesTable,
      )..where((f) => f.id.equals('fav1'))).getSingle();
      expect(fav.name, 'Aniversários');
      expect(fav.numbersJson, '[3,7,14,21,28,42]');
      expect(fav.notes, 'Datas da família');

      await (db.update(
        db.favoriteGamesTable,
      )..where((f) => f.id.equals('fav1'))).write(
        const FavoriteGamesTableCompanion(
          name: Value('Datas Especiais'),
          notes: Value(null),
        ),
      );

      final updated = await (db.select(
        db.favoriteGamesTable,
      )..where((f) => f.id.equals('fav1'))).getSingle();
      expect(updated.name, 'Datas Especiais');
      expect(updated.notes, isNull);

      final deletedCount = await (db.delete(
        db.favoriteGamesTable,
      )..where((f) => f.id.equals('fav1'))).go();
      expect(deletedCount, 1);

      final remaining = await db.select(db.favoriteGamesTable).get();
      expect(remaining, isEmpty);
    });
  });

  group('AppSettingsTable upsert and read', () {
    test('inserts on first write and updates on conflict', () async {
      await db
          .into(db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion.insert(key: 'theme', value: 'dark'),
          );

      final initial = await (db.select(
        db.appSettingsTable,
      )..where((s) => s.key.equals('theme'))).getSingle();
      expect(initial.value, 'dark');

      await db
          .into(db.appSettingsTable)
          .insertOnConflictUpdate(
            AppSettingsTableCompanion.insert(key: 'theme', value: 'light'),
          );

      final updated = await (db.select(
        db.appSettingsTable,
      )..where((s) => s.key.equals('theme'))).getSingle();
      expect(updated.value, 'light');

      final allSettings = await db.select(db.appSettingsTable).get();
      expect(allSettings, hasLength(1));
    });
  });

  group('Migration v1 -> v2', () {
    test(
      'preserves v1 data with megasena default, allows composite PK draws, and keeps FK cascade',
      () async {
        await db.close();
        final tempDir = await Directory.systemTemp.createTemp('ms_mig_v1_v2_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/mega_sena_conferencia.sqlite');

        final rawDb = sqlite.sqlite3.open(dbFile.path);
        try {
          rawDb.execute('PRAGMA foreign_keys = ON;');
          rawDb.execute('''
            CREATE TABLE draws (
              contest_number INTEGER NOT NULL PRIMARY KEY,
              numbers_json TEXT NOT NULL,
              draw_order_json TEXT NULL,
              draw_date_iso TEXT NULL,
              source TEXT NOT NULL,
              accumulated INTEGER NULL CHECK ("accumulated" IN (0, 1)),
              sena_prize REAL NULL,
              quina_prize REAL NULL,
              quadra_prize REAL NULL,
              sena_winners INTEGER NULL,
              quina_winners INTEGER NULL,
              quadra_winners INTEGER NULL,
              next_contest_number INTEGER NULL,
              next_draw_date_iso TEXT NULL,
              estimated_next_prize REAL NULL,
              accumulated_next_prize REAL NULL,
              updated_at_iso TEXT NOT NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE tickets (
              id TEXT NOT NULL PRIMARY KEY,
              title TEXT NULL,
              start_contest INTEGER NOT NULL,
              contest_count INTEGER NOT NULL,
              is_bolao INTEGER NOT NULL CHECK ("is_bolao" IN (0, 1)),
              total_shares INTEGER NOT NULL,
              my_shares INTEGER NOT NULL,
              amount_paid REAL NOT NULL,
              created_at_iso TEXT NOT NULL,
              notes TEXT NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE ticket_games (
              id TEXT NOT NULL PRIMARY KEY,
              ticket_id TEXT NOT NULL REFERENCES tickets (id) ON DELETE CASCADE,
              numbers_json TEXT NOT NULL,
              label TEXT NULL,
              sort_order INTEGER NOT NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE favorite_games (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              numbers_json TEXT NOT NULL,
              created_at_iso TEXT NOT NULL,
              notes TEXT NULL
            );
          ''');
          rawDb.execute('''
            CREATE TABLE app_settings (
              "key" TEXT NOT NULL PRIMARY KEY,
              value TEXT NOT NULL
            );
          ''');

          rawDb.execute('''
            INSERT INTO draws (
              contest_number,
              numbers_json,
              draw_order_json,
              draw_date_iso,
              source,
              accumulated,
              sena_prize,
              quina_prize,
              quadra_prize,
              sena_winners,
              quina_winners,
              quadra_winners,
              next_contest_number,
              next_draw_date_iso,
              estimated_next_prize,
              accumulated_next_prize,
              updated_at_iso
            ) VALUES (
              2800,
              '[4,12,23,35,48,59]',
              '[23,4,59,12,48,35]',
              '2026-12-01',
              'api',
              0,
              12000000.5,
              45000.25,
              950.75,
              1,
              50,
              3200,
              2801,
              '2026-12-03',
              3500000.0,
              0.0,
              '2026-12-01T21:00:00.000Z'
            );
          ''');

          rawDb.execute('''
            INSERT INTO tickets (
              id,
              title,
              start_contest,
              contest_count,
              is_bolao,
              total_shares,
              my_shares,
              amount_paid,
              created_at_iso,
              notes
            ) VALUES (
              't-v1',
              'Bolão v1',
              2800,
              1,
              1,
              10,
              2,
              50.0,
              '2026-12-01T12:00:00.000Z',
              'Nota v1'
            );
          ''');

          rawDb.execute('''
            INSERT INTO ticket_games (
              id,
              ticket_id,
              numbers_json,
              label,
              sort_order
            ) VALUES (
              'tg-v1',
              't-v1',
              '[4,12,23,35,48,59]',
              'Jogo v1',
              0
            );
          ''');

          rawDb.execute('''
            INSERT INTO favorite_games (
              id,
              name,
              numbers_json,
              created_at_iso,
              notes
            ) VALUES (
              'fav-v1',
              'Favorito v1',
              '[1,2,3,4,5,6]',
              '2026-12-01T08:00:00.000Z',
              'Obs v1'
            );
          ''');

          rawDb.execute("INSERT INTO app_settings (\"key\", value) VALUES ('theme', 'dark');");
          rawDb.execute('PRAGMA user_version = 1;');
        } finally {
          rawDb.close();
        }

        final migratedDb = AppDatabase.forTesting(NativeDatabase(dbFile));
        addTearDown(() async {
          await migratedDb.close();
        });

        // Verifica preservação dos registros antigos com gameType == 'megasena'
        final draws = await migratedDb.select(migratedDb.drawsTable).get();
        expect(draws, hasLength(1));
        expect(draws.single.gameType, 'megasena');
        expect(draws.single.contestNumber, 2800);
        expect(draws.single.numbersJson, '[4,12,23,35,48,59]');
        expect(draws.single.secondaryNumbersJson, isNull);
        expect(draws.single.prizeTiersJson, isNull);
        expect(draws.single.secondaryPrizeTiersJson, isNull);

        final tickets = await migratedDb.select(migratedDb.ticketsTable).get();
        expect(tickets, hasLength(1));
        expect(tickets.single.id, 't-v1');
        expect(tickets.single.gameType, 'megasena');

        final ticketGames = await migratedDb
            .select(migratedDb.ticketGamesTable)
            .get();
        expect(ticketGames, hasLength(1));
        expect(ticketGames.single.id, 'tg-v1');
        expect(ticketGames.single.ticketId, 't-v1');

        final favorites = await migratedDb
            .select(migratedDb.favoriteGamesTable)
            .get();
        expect(favorites, hasLength(1));
        expect(favorites.single.id, 'fav-v1');
        expect(favorites.single.gameType, 'megasena');

        // Verifica inserção de novo draw com mesmo contestNumber e gameType diferente
        await migratedDb
            .into(migratedDb.drawsTable)
            .insert(
              DrawsTableCompanion.insert(
                gameType: const Value('lotofacil'),
                contestNumber: 2800,
                numbersJson: '[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]',
                source: 'api',
                updatedAtIso: '2026-12-02T21:00:00.000Z',
              ),
            );

        final allDrawsAfterInsert = await migratedDb
            .select(migratedDb.drawsTable)
            .get();
        expect(allDrawsAfterInsert, hasLength(2));
        expect(
          allDrawsAfterInsert.map((d) => (d.gameType, d.contestNumber)),
          containsAll([('megasena', 2800), ('lotofacil', 2800)]),
        );

        // Verifica PRAGMA foreign_keys = ON e delete cascade em ticket_games
        final fkRows = await migratedDb
            .customSelect('PRAGMA foreign_keys;')
            .get();
        expect(fkRows.single.data.values.first, 1);

        await (migratedDb.delete(
          migratedDb.ticketsTable,
        )..where((t) => t.id.equals('t-v1'))).go();

        final remainingGames = await migratedDb
            .select(migratedDb.ticketGamesTable)
            .get();
        expect(remainingGames, isEmpty);
      },
    );
  });
}
