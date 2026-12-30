import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    DrawsTable,
    TicketsTable,
    TicketGamesTable,
    FavoriteGamesTable,
    AppSettingsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'mega_sena_conferencia'));

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await customStatement('''
          CREATE TABLE draws_v2 (
            game_type TEXT NOT NULL DEFAULT 'megasena',
            contest_number INTEGER NOT NULL,
            numbers_json TEXT NOT NULL,
            secondary_numbers_json TEXT NULL,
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
            prize_tiers_json TEXT NULL,
            secondary_prize_tiers_json TEXT NULL,
            next_contest_number INTEGER NULL,
            next_draw_date_iso TEXT NULL,
            estimated_next_prize REAL NULL,
            accumulated_next_prize REAL NULL,
            updated_at_iso TEXT NOT NULL,
            PRIMARY KEY (game_type, contest_number)
          );
        ''');

        await customStatement('''
          INSERT INTO draws_v2 (
            game_type,
            contest_number,
            numbers_json,
            secondary_numbers_json,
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
            prize_tiers_json,
            secondary_prize_tiers_json,
            next_contest_number,
            next_draw_date_iso,
            estimated_next_prize,
            accumulated_next_prize,
            updated_at_iso
          )
          SELECT
            'megasena',
            contest_number,
            numbers_json,
            NULL,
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
            NULL,
            NULL,
            next_contest_number,
            next_draw_date_iso,
            estimated_next_prize,
            accumulated_next_prize,
            updated_at_iso
          FROM draws;
        ''');

        await customStatement('DROP TABLE draws;');
        await customStatement('ALTER TABLE draws_v2 RENAME TO draws;');

        await m.addColumn(ticketsTable, ticketsTable.gameType);
        await m.addColumn(favoriteGamesTable, favoriteGamesTable.gameType);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
