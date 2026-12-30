import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/favorite_game.dart';
import '../../domain/models/lottery_game_type.dart';
import '../database/app_database.dart';

/// Repositório responsável pela persistência de jogos favoritos no SQLite.
class FavoriteGameRepository {
  FavoriteGameRepository(this._db);

  final AppDatabase _db;

  /// Observa todos os favoritos ordenados por [FavoriteGame.createdAt] DESC.
  Stream<List<FavoriteGame>> watchAllFavorites() {
    final query = _db.select(_db.favoriteGamesTable)
      ..orderBy([(f) => OrderingTerm.desc(f.createdAtIso)]);

    return query.watch().map((rows) {
      final favorites = rows.map(_mapRowToFavorite).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return favorites;
    });
  }

  /// Retorna todos os favoritos ordenados por [FavoriteGame.createdAt] DESC.
  Future<List<FavoriteGame>> getAllFavorites() async {
    final query = _db.select(_db.favoriteGamesTable)
      ..orderBy([(f) => OrderingTerm.desc(f.createdAtIso)]);

    final rows = await query.get();
    final favorites = rows.map(_mapRowToFavorite).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return favorites;
  }

  /// Salva (insere ou atualiza) um jogo favorito.
  Future<void> saveFavorite(FavoriteGame favorite) async {
    await _db
        .into(_db.favoriteGamesTable)
        .insertOnConflictUpdate(_mapFavoriteToCompanion(favorite));
  }

  /// Remove um jogo favorito pelo [id].
  Future<void> deleteFavorite(String id) async {
    await (_db.delete(_db.favoriteGamesTable)..where((f) => f.id.equals(id)))
        .go();
  }

  /// Substitui todos os favoritos persistidos pelos fornecidos em uma única transação.
  Future<void> replaceAllFavorites(List<FavoriteGame> favorites) async {
    await _db.transaction(() async {
      await _db.delete(_db.favoriteGamesTable).go();
      await _db.batch((batch) {
        for (final favorite in favorites) {
          batch.insert(
            _db.favoriteGamesTable,
            _mapFavoriteToCompanion(favorite),
          );
        }
      });
    });
  }

  FavoriteGamesTableCompanion _mapFavoriteToCompanion(FavoriteGame favorite) {
    return FavoriteGamesTableCompanion.insert(
      id: favorite.id,
      gameType: Value(favorite.gameType.apiSlug),
      name: favorite.name,
      numbersJson: jsonEncode(favorite.numbers),
      createdAtIso: favorite.createdAt.toUtc().toIso8601String(),
      notes: Value(favorite.notes),
    );
  }

  FavoriteGame _mapRowToFavorite(FavoriteGamesTableData row) {
    final gameType =
        LotteryGameType.tryFromSlug(row.gameType) ?? LotteryGameType.megaSena;
    return FavoriteGame(
      id: row.id,
      name: row.name,
      numbers: (jsonDecode(row.numbersJson) as List<dynamic>)
          .map((value) => (value as num).toInt())
          .toList(),
      createdAt: DateTime.parse(row.createdAtIso),
      notes: row.notes,
      gameType: gameType,
    );
  }
}
