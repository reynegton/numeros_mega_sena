import 'package:drift/drift.dart';

class DrawsTable extends Table {
  @override
  String get tableName => 'draws';

  TextColumn get gameType => text().withDefault(const Constant('megasena'))();
  IntColumn get contestNumber => integer()();
  TextColumn get numbersJson => text()();
  TextColumn get secondaryNumbersJson => text().nullable()();
  TextColumn get drawOrderJson => text().nullable()();
  TextColumn get drawDateIso => text().nullable()();
  TextColumn get source => text()();
  BoolColumn get accumulated => boolean().nullable()();
  RealColumn get senaPrize => real().nullable()();
  RealColumn get quinaPrize => real().nullable()();
  RealColumn get quadraPrize => real().nullable()();
  IntColumn get senaWinners => integer().nullable()();
  IntColumn get quinaWinners => integer().nullable()();
  IntColumn get quadraWinners => integer().nullable()();
  TextColumn get prizeTiersJson => text().nullable()();
  TextColumn get secondaryPrizeTiersJson => text().nullable()();
  IntColumn get nextContestNumber => integer().nullable()();
  TextColumn get nextDrawDateIso => text().nullable()();
  RealColumn get estimatedNextPrize => real().nullable()();
  RealColumn get accumulatedNextPrize => real().nullable()();
  TextColumn get updatedAtIso => text()();

  @override
  Set<Column> get primaryKey => {gameType, contestNumber};
}

class TicketsTable extends Table {
  @override
  String get tableName => 'tickets';

  TextColumn get id => text()();
  TextColumn get gameType => text().withDefault(const Constant('megasena'))();
  TextColumn get title => text().nullable()();
  IntColumn get startContest => integer()();
  IntColumn get contestCount => integer()();
  BoolColumn get isBolao => boolean()();
  IntColumn get totalShares => integer()();
  IntColumn get myShares => integer()();
  RealColumn get amountPaid => real()();
  TextColumn get createdAtIso => text()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class TicketGamesTable extends Table {
  @override
  String get tableName => 'ticket_games';

  TextColumn get id => text()();
  TextColumn get ticketId =>
      text().references(TicketsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get numbersJson => text()();
  TextColumn get label => text().nullable()();
  IntColumn get sortOrder => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

class FavoriteGamesTable extends Table {
  @override
  String get tableName => 'favorite_games';

  TextColumn get id => text()();
  TextColumn get gameType => text().withDefault(const Constant('megasena'))();
  TextColumn get name => text()();
  TextColumn get numbersJson => text()();
  TextColumn get createdAtIso => text()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
