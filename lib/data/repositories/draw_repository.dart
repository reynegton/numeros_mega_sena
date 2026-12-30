import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import '../../domain/models/sync_draw_outcome.dart';
import '../database/app_database.dart';
import '../services/lottery_api_service.dart';

export '../../domain/models/sync_draw_outcome.dart';

/// Repositório responsável por persistir e sincronizar resultados de sorteios.
class DrawRepository {
  DrawRepository({required this._db, required this._apiService});

  final AppDatabase _db;
  final LotteryApiService _apiService;

  StreamController<List<DrawResult>>? _allDrawsController;
  StreamSubscription<List<DrawResult>>? _allDrawsSubscription;
  List<DrawResult>? _cachedAllDraws;
  Future<void>? _pendingCancelFuture;
  bool _isDisposed = false;
  Future<void>? _disposeFuture;

  /// Observa todos os concursos salvos, ordenados do mais recente ao mais antigo.
  ///
  /// Compartilha uma única assinatura no Drift enquanto houver ouvintes ativos
  /// e faz replay imediato do último snapshot em cache para assinantes tardios.
  Stream<List<DrawResult>> watchAllDraws() {
    if (_isDisposed) {
      return Stream<List<DrawResult>>.multi(
        (subscriber) => subscriber.close(),
        isBroadcast: true,
      );
    }

    final controller = _ensureAllDrawsController();
    return Stream<List<DrawResult>>.multi((subscriber) {
      if (_isDisposed || controller.isClosed) {
        subscriber.close();
        return;
      }

      final cached = _cachedAllDraws;
      if (cached != null) {
        subscriber.add(cached);
      }

      final subscription = controller.stream.listen(
        subscriber.add,
        onError: subscriber.addError,
        onDone: subscriber.close,
      );
      subscriber.onCancel = subscription.cancel;
    }, isBroadcast: true);
  }

  /// Observa todos os concursos salvos de [gameType], ordenados do mais recente ao mais antigo.
  ///
  /// Deriva do stream compartilhado [watchAllDraws] sem abrir nova query no Drift.
  Stream<List<DrawResult>> watchDrawsFor(LotteryGameType gameType) {
    return watchAllDraws().map(
      (draws) => List<DrawResult>.unmodifiable(
        draws.where((draw) => draw.gameType == gameType),
      ),
    );
  }

  StreamController<List<DrawResult>> _ensureAllDrawsController() {
    final existing = _allDrawsController;
    if (existing != null && !existing.isClosed) {
      return existing;
    }

    final controller = StreamController<List<DrawResult>>.broadcast(
      sync: true,
      onListen: _startAllDrawsSubscription,
      onCancel: _stopAllDrawsSubscription,
    );
    _allDrawsController = controller;
    return controller;
  }

  void _startAllDrawsSubscription() {
    if (_isDisposed || _allDrawsSubscription != null) {
      return;
    }

    final query = _db.select(_db.drawsTable)
      ..orderBy([(t) => OrderingTerm.desc(t.contestNumber)]);

    _allDrawsSubscription = query
        .watch()
        .map((rows) => List<DrawResult>.unmodifiable(rows.map(_mapRowToDraw)))
        .listen(
          (draws) {
            if (_isDisposed) {
              return;
            }
            _cachedAllDraws = draws;
            final controller = _allDrawsController;
            if (controller != null && !controller.isClosed) {
              controller.add(draws);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (_isDisposed) {
              return;
            }
            final controller = _allDrawsController;
            if (controller != null && !controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
          onDone: () {
            _allDrawsSubscription = null;
            _cachedAllDraws = null;
            final controller = _allDrawsController;
            _allDrawsController = null;
            if (controller != null && !controller.isClosed) {
              unawaited(
                controller.close().catchError((Object _, StackTrace _) {}),
              );
            }
          },
        );
  }

  void _stopAllDrawsSubscription() {
    final subscription = _allDrawsSubscription;
    _allDrawsSubscription = null;
    _cachedAllDraws = null;
    if (subscription == null) {
      return;
    }

    final previousCancel = _pendingCancelFuture;
    late final Future<void> cancelFuture;
    cancelFuture = Future.wait<void>([
      ?previousCancel,
      subscription.cancel().catchError((Object _, StackTrace _) {}),
    ]).whenComplete(() {
      if (identical(_pendingCancelFuture, cancelFuture)) {
        _pendingCancelFuture = null;
      }
    });
    _pendingCancelFuture = cancelFuture;
  }

  /// Cancela a assinatura compartilhada do Drift e fecha o controller ativo.
  ///
  /// É seguro chamar múltiplas vezes (idempotente).
  Future<void> dispose() {
    return _disposeFuture ??= _performDispose();
  }

  Future<void> _performDispose() async {
    _isDisposed = true;
    final pendingCancel = _pendingCancelFuture;
    final subscription = _allDrawsSubscription;
    _allDrawsSubscription = null;
    _cachedAllDraws = null;
    final controller = _allDrawsController;
    _allDrawsController = null;
    try {
      await Future.wait<void>([
        ?pendingCancel,
        if (subscription != null) subscription.cancel(),
      ]);
    } finally {
      if (controller != null && !controller.isClosed) {
        await controller.close();
      }
    }
  }

  /// Observa o concurso de maior número salvo no banco para [gameType].
  Stream<DrawResult?> watchLatestDraw({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final query = _db.select(_db.drawsTable)
      ..where((t) => t.gameType.equals(gameType.apiSlug))
      ..orderBy([(t) => OrderingTerm.desc(t.contestNumber)])
      ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _mapRowToDraw(row),
    );
  }

  /// Busca um concurso específico de [gameType] no banco local.
  Future<DrawResult?> getDraw(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final query = _db.select(_db.drawsTable)
      ..where(
        (t) =>
            t.gameType.equals(gameType.apiSlug) &
            t.contestNumber.equals(contestNumber),
      );
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapRowToDraw(row);
  }

  /// Retorna todos os concursos salvos (opcionalmente filtrados por [gameType]),
  /// ordenados por número descendente.
  Future<List<DrawResult>> getAllDraws({LotteryGameType? gameType}) async {
    final query = _db.select(_db.drawsTable)
      ..orderBy([(t) => OrderingTerm.desc(t.contestNumber)]);
    if (gameType != null) {
      query.where((t) => t.gameType.equals(gameType.apiSlug));
    }
    final rows = await query.get();
    return rows.map(_mapRowToDraw).toList();
  }

  /// Sincroniza o último resultado oficial via API e atualiza o banco local.
  Future<SyncDrawOutcome> syncLatestDraw({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final official = await _apiService.fetchLatest(gameType: gameType);
    return _upsertOfficialDraw(official);
  }

  /// Sincroniza um concurso específico via API e atualiza o banco local.
  Future<SyncDrawOutcome> syncContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final official = await _apiService.fetchByContest(
      contestNumber,
      gameType: gameType,
    );
    return _upsertOfficialDraw(official);
  }

  /// Baixa o histórico compacto e insere em batch apenas concursos ainda ausentes.
  ///
  /// Registros existentes (oficiais com rateio ou manuais) nunca são sobrescritos.
  Future<int> syncFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    if (!gameType.spec.supportsCompactHistory) {
      return 0;
    }

    final history = await _apiService.fetchFullCompactHistory(
      gameType: gameType,
    );
    if (history.isEmpty) {
      return 0;
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();

    return _db.transaction(() async {
      final contestNumberQuery = _db.selectOnly(_db.drawsTable)
        ..addColumns([_db.drawsTable.contestNumber])
        ..where(_db.drawsTable.gameType.equals(gameType.apiSlug));
      final existingRows = await contestNumberQuery.get();
      final existingNumbers = <int>{
        for (final row in existingRows) row.read(_db.drawsTable.contestNumber)!,
      };

      final companions = <DrawsTableCompanion>[];
      for (final draw in history) {
        if (existingNumbers.add(draw.contestNumber)) {
          companions.add(
            _mapDrawToCompanion(
              draw,
              source: DrawSource.api,
              updatedAtIso: nowIso,
            ),
          );
        }
      }

      if (companions.isEmpty) {
        return 0;
      }

      await _db.batch((batch) {
        batch.insertAll(
          _db.drawsTable,
          companions,
          mode: InsertMode.insertOrIgnore,
        );
      });

      return companions.length;
    });
  }

  /// Salva um resultado manual provisório no banco local.
  ///
  /// Lança [ArgumentError] se [draw.isSimulation] for `true`.
  Future<void> saveManualDraw(DrawResult draw) async {
    if (draw.isSimulation) {
      throw ArgumentError.value(
        draw,
        'draw',
        'Resultados de simulação não podem ser salvos no banco de dados.',
      );
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await _db
        .into(_db.drawsTable)
        .insertOnConflictUpdate(
          _mapDrawToCompanion(
            draw,
            source: DrawSource.manual,
            updatedAtIso: nowIso,
          ),
        );
  }

  /// Exclui um concurso de [gameType] somente se ele existir com origem manual.
  ///
  /// Retorna `true` se o registro foi removido.
  Future<bool> deleteManualDraw(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final deletedCount =
        await (_db.delete(_db.drawsTable)..where(
              (t) =>
                  t.gameType.equals(gameType.apiSlug) &
                  t.contestNumber.equals(contestNumber) &
                  t.source.equals(DrawSource.manual.name),
            ))
            .go();
    return deletedCount > 0;
  }

  Future<SyncDrawOutcome> _upsertOfficialDraw(DrawResult official) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();

    return _db.transaction(() async {
      final existingRow =
          await (_db.select(_db.drawsTable)..where(
                (t) =>
                    t.gameType.equals(official.gameType.apiSlug) &
                    t.contestNumber.equals(official.contestNumber),
              ))
              .getSingleOrNull();

      final normalizedOfficial = _withSource(official, DrawSource.api);

      await _db
          .into(_db.drawsTable)
          .insertOnConflictUpdate(
            _mapDrawToCompanion(
              normalizedOfficial,
              source: DrawSource.api,
              updatedAtIso: nowIso,
            ),
          );

      if (existingRow != null && existingRow.source == DrawSource.manual.name) {
        final previousManual = _mapRowToDraw(existingRow);
        return SyncDrawOutcome(
          draw: normalizedOfficial,
          replacedManualDraw: true,
          diff: previousManual.compareWith(normalizedOfficial),
        );
      }

      return SyncDrawOutcome(
        draw: normalizedOfficial,
        replacedManualDraw: false,
      );
    });
  }

  DrawResult _withSource(DrawResult draw, DrawSource source) {
    if (draw.source == source && !draw.isSimulation) {
      return draw;
    }

    return DrawResult(
      contestNumber: draw.contestNumber,
      numbers: draw.numbers,
      source: source,
      gameType: draw.gameType,
      secondaryNumbers: draw.secondaryNumbers,
      drawDate: draw.drawDate,
      drawOrder: draw.drawOrder,
      accumulated: draw.accumulated,
      senaPrize: draw.senaPrize,
      quinaPrize: draw.quinaPrize,
      quadraPrize: draw.quadraPrize,
      senaWinners: draw.senaWinners,
      quinaWinners: draw.quinaWinners,
      quadraWinners: draw.quadraWinners,
      prizeTiers: draw.prizeTiers,
      secondaryPrizeTiers: draw.secondaryPrizeTiers,
      nextContestNumber: draw.nextContestNumber,
      nextDrawDate: draw.nextDrawDate,
      estimatedNextPrize: draw.estimatedNextPrize,
      accumulatedNextPrize: draw.accumulatedNextPrize,
    );
  }

  DrawsTableCompanion _mapDrawToCompanion(
    DrawResult draw, {
    required DrawSource source,
    required String updatedAtIso,
  }) {
    return DrawsTableCompanion.insert(
      gameType: Value(draw.gameType.apiSlug),
      contestNumber: draw.contestNumber,
      numbersJson: jsonEncode(draw.numbers),
      secondaryNumbersJson: Value(
        draw.secondaryNumbers == null
            ? null
            : jsonEncode(draw.secondaryNumbers),
      ),
      drawOrderJson: Value(
        draw.drawOrder == null ? null : jsonEncode(draw.drawOrder),
      ),
      drawDateIso: Value(draw.drawDate?.toIso8601String()),
      source: source.name,
      accumulated: Value(draw.accumulated),
      senaPrize: Value(draw.senaPrize),
      quinaPrize: Value(draw.quinaPrize),
      quadraPrize: Value(draw.quadraPrize),
      senaWinners: Value(draw.senaWinners),
      quinaWinners: Value(draw.quinaWinners),
      quadraWinners: Value(draw.quadraWinners),
      prizeTiersJson: Value(_encodePrizeTiers(draw.prizeTiers)),
      secondaryPrizeTiersJson: Value(
        _encodePrizeTiers(draw.secondaryPrizeTiers),
      ),
      nextContestNumber: Value(draw.nextContestNumber),
      nextDrawDateIso: Value(draw.nextDrawDate?.toIso8601String()),
      estimatedNextPrize: Value(draw.estimatedNextPrize),
      accumulatedNextPrize: Value(draw.accumulatedNextPrize),
      updatedAtIso: updatedAtIso,
    );
  }

  DrawResult _mapRowToDraw(DrawsTableData row) {
    final gameType =
        LotteryGameType.tryFromSlug(row.gameType) ?? LotteryGameType.megaSena;
    final numbers = (jsonDecode(row.numbersJson) as List<dynamic>)
        .map((item) => (item as num).toInt())
        .toList();
    final secondaryNumbers = row.secondaryNumbersJson == null
        ? null
        : (jsonDecode(row.secondaryNumbersJson!) as List<dynamic>)
              .map((item) => (item as num).toInt())
              .toList();
    final drawOrder = row.drawOrderJson == null
        ? null
        : (jsonDecode(row.drawOrderJson!) as List<dynamic>)
              .map((item) => (item as num).toInt())
              .toList();

    return DrawResult(
      contestNumber: row.contestNumber,
      numbers: numbers,
      source: row.source == DrawSource.manual.name
          ? DrawSource.manual
          : DrawSource.api,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
      drawDate: row.drawDateIso == null
          ? null
          : DateTime.tryParse(row.drawDateIso!),
      drawOrder: drawOrder,
      accumulated: row.accumulated,
      senaPrize: row.senaPrize,
      quinaPrize: row.quinaPrize,
      quadraPrize: row.quadraPrize,
      senaWinners: row.senaWinners,
      quinaWinners: row.quinaWinners,
      quadraWinners: row.quadraWinners,
      prizeTiers: _decodePrizeTiers(row.prizeTiersJson),
      secondaryPrizeTiers: _decodePrizeTiers(row.secondaryPrizeTiersJson),
      nextContestNumber: row.nextContestNumber,
      nextDrawDate: row.nextDrawDateIso == null
          ? null
          : DateTime.tryParse(row.nextDrawDateIso!),
      estimatedNextPrize: row.estimatedNextPrize,
      accumulatedNextPrize: row.accumulatedNextPrize,
    );
  }

  String? _encodePrizeTiers(List<PrizeTierResult>? tiers) {
    if (tiers == null) return null;
    return jsonEncode(
      tiers
          .map(
            (tier) => <String, Object?>{
              'tier': tier.tier,
              'hitCount': tier.hitCount,
              'label': tier.label,
              'winners': tier.winners,
              'prize': tier.prize,
            },
          )
          .toList(),
    );
  }

  List<PrizeTierResult>? _decodePrizeTiers(String? rawJson) {
    if (rawJson == null) return null;
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded.map((item) {
      final map = item as Map<String, dynamic>;
      return PrizeTierResult(
        tier: (map['tier'] as num).toInt(),
        hitCount: (map['hitCount'] as num).toInt(),
        label: map['label'] as String,
        winners: (map['winners'] as num?)?.toInt(),
        prize: (map['prize'] as num?)?.toDouble(),
      );
    }).toList();
  }
}
