import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/lottery_game_type.dart';
import '../../domain/models/ticket.dart';
import '../database/app_database.dart';

/// Repositório responsável pela persistência de bilhetes e seus jogos no SQLite.
class TicketRepository {
  TicketRepository(this._db);

  final AppDatabase _db;

  /// Observa todos os bilhetes ordenados por [Ticket.createdAt] DESC,
  /// com os jogos de cada bilhete ordenados por `sortOrder` ASC.
  Stream<List<Ticket>> watchAllTickets() {
    final query = _db.select(_db.ticketsTable).join([
      leftOuterJoin(
        _db.ticketGamesTable,
        _db.ticketGamesTable.ticketId.equalsExp(_db.ticketsTable.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.ticketsTable.createdAtIso),
        OrderingTerm.asc(_db.ticketGamesTable.sortOrder),
      ]);

    return query.watch().map(_mapJoinedRowsToTickets);
  }

  /// Retorna todos os bilhetes ordenados por [Ticket.createdAt] DESC,
  /// com os jogos de cada bilhete ordenados por `sortOrder` ASC.
  Future<List<Ticket>> getAllTickets() async {
    final query = _db.select(_db.ticketsTable).join([
      leftOuterJoin(
        _db.ticketGamesTable,
        _db.ticketGamesTable.ticketId.equalsExp(_db.ticketsTable.id),
      ),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.ticketsTable.createdAtIso),
        OrderingTerm.asc(_db.ticketGamesTable.sortOrder),
      ]);

    final rows = await query.get();
    return _mapJoinedRowsToTickets(rows);
  }

  /// Busca um bilhete pelo [id], ou retorna `null` caso não exista.
  Future<Ticket?> getTicketById(String id) async {
    final query = _db.select(_db.ticketsTable).join([
      leftOuterJoin(
        _db.ticketGamesTable,
        _db.ticketGamesTable.ticketId.equalsExp(_db.ticketsTable.id),
      ),
    ])
      ..where(_db.ticketsTable.id.equals(id))
      ..orderBy([OrderingTerm.asc(_db.ticketGamesTable.sortOrder)]);

    final rows = await query.get();
    if (rows.isEmpty) return null;
    final tickets = _mapJoinedRowsToTickets(rows);
    return tickets.isEmpty ? null : tickets.first;
  }

  /// Salva (insere ou atualiza) um bilhete e substitui seus jogos mantendo a ordem.
  Future<void> saveTicket(Ticket ticket) async {
    await _db.transaction(() async {
      await _upsertTicket(ticket);
      await (_db.delete(_db.ticketGamesTable)
            ..where((g) => g.ticketId.equals(ticket.id)))
          .go();
      await _insertGames(ticket.id, ticket.games);
    });
  }

  /// Remove um bilhete pelo [id]. Os jogos associados são removidos em cascata.
  Future<void> deleteTicket(String id) async {
    await (_db.delete(_db.ticketsTable)..where((t) => t.id.equals(id))).go();
  }

  /// Substitui todos os bilhetes persistidos pelos fornecidos em uma única transação.
  Future<void> replaceAllTickets(List<Ticket> tickets) async {
    await _db.transaction(() async {
      await _db.delete(_db.ticketGamesTable).go();
      await _db.delete(_db.ticketsTable).go();

      for (final ticket in tickets) {
        await _upsertTicket(ticket);
        await _insertGames(ticket.id, ticket.games);
      }
    });
  }

  Future<void> _upsertTicket(Ticket ticket) {
    return _db.into(_db.ticketsTable).insertOnConflictUpdate(
      TicketsTableCompanion.insert(
        id: ticket.id,
        gameType: Value(ticket.gameType.apiSlug),
        title: Value(ticket.title),
        startContest: ticket.startContest,
        contestCount: ticket.contestCount,
        isBolao: ticket.isBolao,
        totalShares: ticket.totalShares,
        myShares: ticket.myShares,
        amountPaid: ticket.amountPaid,
        createdAtIso: ticket.createdAt.toUtc().toIso8601String(),
        notes: Value(ticket.notes),
      ),
    );
  }

  Future<void> _insertGames(String ticketId, List<TicketGame> games) async {
    await _db.batch((batch) {
      for (var index = 0; index < games.length; index++) {
        final game = games[index];
        batch.insert(
          _db.ticketGamesTable,
          TicketGamesTableCompanion.insert(
            id: game.id,
            ticketId: ticketId,
            numbersJson: jsonEncode(game.numbers),
            label: Value(game.label),
            sortOrder: index,
          ),
        );
      }
    });
  }

  List<Ticket> _mapJoinedRowsToTickets(List<TypedResult> rows) {
    final ticketRows = <String, TicketsTableData>{};
    final gamesByTicket = <String, List<TicketGamesTableData>>{};

    for (final row in rows) {
      final ticketData = row.readTable(_db.ticketsTable);
      ticketRows.putIfAbsent(ticketData.id, () => ticketData);

      final gameData = row.readTableOrNull(_db.ticketGamesTable);
      if (gameData != null) {
        gamesByTicket.putIfAbsent(ticketData.id, () => []).add(gameData);
      }
    }

    final tickets = <Ticket>[];
    for (final entry in ticketRows.entries) {
      final data = entry.value;
      final gameRows = gamesByTicket[entry.key] ?? const [];
      if (gameRows.isEmpty) {
        continue;
      }

      final sortedGameRows = [...gameRows]
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final gameType =
          LotteryGameType.tryFromSlug(data.gameType) ??
          LotteryGameType.megaSena;

      final games = sortedGameRows
          .map(
            (g) => TicketGame(
              id: g.id,
              numbers: (jsonDecode(g.numbersJson) as List<dynamic>)
                  .map((value) => (value as num).toInt())
                  .toList(),
              label: g.label,
              gameType: gameType,
            ),
          )
          .toList();

      tickets.add(
        Ticket(
          id: data.id,
          gameType: gameType,
          title: data.title,
          startContest: data.startContest,
          contestCount: data.contestCount,
          games: games,
          isBolao: data.isBolao,
          totalShares: data.totalShares,
          myShares: data.myShares,
          amountPaid: data.amountPaid,
          createdAt: DateTime.parse(data.createdAtIso),
          notes: data.notes,
        ),
      );
    }

    tickets.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tickets;
  }
}
