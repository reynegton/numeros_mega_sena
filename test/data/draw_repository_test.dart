import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart'
    show ApplyInterceptor, QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';

class _CountingQueryInterceptor extends QueryInterceptor {
  int drawsSelectCount = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (statement.contains('FROM "draws"')) {
      drawsSelectCount++;
    }
    return super.runSelect(executor, statement, args);
  }
}

Map<String, dynamic> _caixaPayload({
  required int numero,
  required List<String> dezenas,
  bool acumulado = false,
  double senaPrize = 15000000.0,
  double quinaPrize = 45000.0,
  double quadraPrize = 950.0,
}) => {
  'numero': numero,
  'dataApuracao': '10/04/2025',
  'listaDezenas': dezenas,
  'dezenasSorteadasOrdemSorteio': dezenas.reversed.toList(),
  'acumulado': acumulado,
  'listaRateioPremio': [
    {
      'faixa': 1,
      'numeroDeGanhadores': acumulado ? 0 : 1,
      'valorPremio': senaPrize,
    },
    {'faixa': 2, 'numeroDeGanhadores': 40, 'valorPremio': quinaPrize},
    {'faixa': 3, 'numeroDeGanhadores': 3100, 'valorPremio': quadraPrize},
  ],
  'numeroConcursoProximo': numero + 1,
  'dataProximoConcurso': '12/04/2025',
  'valorEstimadoProximoConcurso': 38000000.0,
  'valorAcumuladoProximoConcurso': acumulado ? 32000000.0 : 0.0,
};

http.Response _jsonResponse(Object payload, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(payload),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('saveManualDraw e deleteManualDraw', () {
    test('saveManualDraw salva resultado manual com source manual', () async {
      final apiService = LotteryApiService(
        client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
      );
      final repository = DrawRepository(db: db, apiService: apiService);

      final manual = DrawResult(
        contestNumber: 2850,
        numbers: [56, 5, 23, 12, 45, 34],
        source: DrawSource.api,
        drawDate: DateTime(2025, 4, 10),
      );

      await repository.saveManualDraw(manual);

      final saved = await repository.getDraw(2850);
      expect(saved, isNotNull);
      expect(saved!.contestNumber, 2850);
      expect(saved.source, DrawSource.manual);
      expect(saved.numbers, [5, 12, 23, 34, 45, 56]);
    });

    test('saveManualDraw rejeita simulação com ArgumentError', () async {
      final apiService = LotteryApiService(
        client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
      );
      final repository = DrawRepository(db: db, apiService: apiService);

      final simulation = DrawResult.simulation(
        contestNumber: 2851,
        numbers: [1, 2, 3, 4, 5, 6],
      );

      await expectLater(
        repository.saveManualDraw(simulation),
        throwsA(isA<ArgumentError>()),
      );

      expect(await repository.getDraw(2851), isNull);
    });

    test('deleteManualDraw exclui manual e preserva oficial', () async {
      final apiService = LotteryApiService(
        client: MockClient((request) async {
          return _jsonResponse(
            _caixaPayload(
              numero: 2850,
              dezenas: ['05', '12', '23', '34', '45', '56'],
            ),
          );
        }),
      );
      final repository = DrawRepository(db: db, apiService: apiService);

      await repository.syncContest(2850);
      await repository.saveManualDraw(
        DrawResult.manualProvisional(
          contestNumber: 2851,
          numbers: [1, 2, 3, 4, 5, 6],
        ),
      );

      expect(await repository.deleteManualDraw(2850), isFalse);
      expect(await repository.getDraw(2850), isNotNull);

      expect(await repository.deleteManualDraw(2851), isTrue);
      expect(await repository.getDraw(2851), isNull);

      expect(await repository.deleteManualDraw(9999), isFalse);
    });
  });

  group('Streams e consultas ordenadas', () {
    test('watchAllDraws, getAllDraws e watchLatestDraw ordenam DESC', () async {
      final apiService = LotteryApiService(
        client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
      );
      final repository = DrawRepository(db: db, apiService: apiService);

      await repository.saveManualDraw(
        DrawResult.manualProvisional(
          contestNumber: 2800,
          numbers: [1, 2, 3, 4, 5, 6],
        ),
      );
      await repository.saveManualDraw(
        DrawResult.manualProvisional(
          contestNumber: 2810,
          numbers: [7, 8, 9, 10, 11, 12],
        ),
      );
      await repository.saveManualDraw(
        DrawResult.manualProvisional(
          contestNumber: 2805,
          numbers: [13, 14, 15, 16, 17, 18],
        ),
      );

      final all = await repository.getAllDraws();
      expect(all.map((d) => d.contestNumber).toList(), [2810, 2805, 2800]);

      final watchedAll = await repository.watchAllDraws().first;
      expect(watchedAll.map((d) => d.contestNumber).toList(), [
        2810,
        2805,
        2800,
      ]);

      final latest = await repository.watchLatestDraw().first;
      expect(latest?.contestNumber, 2810);
    });
  });

  group('watchAllDraws compartilhado e dispose', () {
    test(
      'múltiplos assinantes simultâneos recebem atualizações de inserção e atualização',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: db, apiService: apiService);
        addTearDown(repository.dispose);

        final events1 = <List<DrawResult>>[];
        final events2 = <List<DrawResult>>[];
        final events3 = <List<DrawResult>>[];

        Future<void> waitForCount(
          List<List<DrawResult>> events,
          int count,
        ) async {
          while (events.length < count) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
        }

        final sub1 = repository.watchAllDraws().listen(events1.add);
        final sub2 = repository.watchAllDraws().listen(events2.add);
        final sub3 = repository.watchAllDraws().listen(events3.add);

        await Future.wait([
          waitForCount(events1, 1),
          waitForCount(events2, 1),
          waitForCount(events3, 1),
        ]);
        expect(events1.first, isEmpty);
        expect(events2.first, isEmpty);
        expect(events3.first, isEmpty);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );

        await Future.wait([
          waitForCount(events1, 2),
          waitForCount(events2, 2),
          waitForCount(events3, 2),
        ]);
        expect(events1[1].map((d) => d.contestNumber).toList(), [2800]);
        expect(events2[1].map((d) => d.contestNumber).toList(), [2800]);
        expect(events3[1].map((d) => d.contestNumber).toList(), [2800]);
        expect(identical(events1[1], events2[1]), isTrue);
        expect(identical(events2[1], events3[1]), isTrue);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [10, 20, 30, 40, 50, 60],
          ),
        );

        await Future.wait([
          waitForCount(events1, 3),
          waitForCount(events2, 3),
          waitForCount(events3, 3),
        ]);
        expect(events1[2].single.numbers, [10, 20, 30, 40, 50, 60]);
        expect(events2[2].single.numbers, [10, 20, 30, 40, 50, 60]);
        expect(events3[2].single.numbers, [10, 20, 30, 40, 50, 60]);
        expect(identical(events1[2], events2[2]), isTrue);
        expect(identical(events2[2], events3[2]), isTrue);

        await sub1.cancel();
        await sub2.cancel();
        await sub3.cancel();
      },
    );

    test(
      'assinante tardio recebe imediatamente o último snapshot imutável em cache sem nova escrita e recebe próximas atualizações',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: db, apiService: apiService);
        addTearDown(repository.dispose);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );

        final firstListenerEvents = <List<DrawResult>>[];
        final firstGotInitial = Completer<void>();
        final sub1 = repository.watchAllDraws().listen((draws) {
          firstListenerEvents.add(draws);
          if (!firstGotInitial.isCompleted) {
            firstGotInitial.complete();
          }
        });
        await firstGotInitial.future;

        final lateListenerEvents = <List<DrawResult>>[];
        final lateGotReplay = Completer<void>();
        final sub2 = repository.watchAllDraws().listen((draws) {
          lateListenerEvents.add(draws);
          if (!lateGotReplay.isCompleted) {
            lateGotReplay.complete();
          }
        });
        await lateGotReplay.future;

        expect(lateListenerEvents, hasLength(1));
        expect(
          identical(lateListenerEvents.single, firstListenerEvents.single),
          isTrue,
        );
        expect(
          () => lateListenerEvents.single.add(
            DrawResult.manualProvisional(
              contestNumber: 2801,
              numbers: [7, 8, 9, 10, 11, 12],
            ),
          ),
          throwsUnsupportedError,
        );

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2801,
            numbers: [7, 8, 9, 10, 11, 12],
          ),
        );

        while (firstListenerEvents.length < 2 ||
            lateListenerEvents.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(
          firstListenerEvents[1].map((d) => d.contestNumber).toList(),
          [2801, 2800],
        );
        expect(
          lateListenerEvents[1].map((d) => d.contestNumber).toList(),
          [2801, 2800],
        );
        expect(
          identical(firstListenerEvents[1], lateListenerEvents[1]),
          isTrue,
        );

        await sub1.cancel();
        await sub2.cancel();
      },
    );

    test(
      'após todos os assinantes cancelarem, novo assinante inicia nova query e recebe estado atualizado do banco',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: db, apiService: apiService);
        addTearDown(repository.dispose);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );

        final sub1Events = <List<DrawResult>>[];
        final sub2Events = <List<DrawResult>>[];
        final sub1 = repository.watchAllDraws().listen(sub1Events.add);
        final sub2 = repository.watchAllDraws().listen(sub2Events.add);

        while (sub1Events.isEmpty || sub2Events.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        final cachedBeforeCancel = sub1Events.single;

        await sub1.cancel();
        await sub2.cancel();

        // Escrita ocorre sem nenhum assinante ativo.
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2801,
            numbers: [7, 8, 9, 10, 11, 12],
          ),
        );

        final freshSnapshot = await repository.watchAllDraws().first;
        expect(freshSnapshot.map((d) => d.contestNumber).toList(), [
          2801,
          2800,
        ]);
        expect(identical(freshSnapshot, cachedBeforeCancel), isFalse);
      },
    );

    test(
      'erros no stream compartilhado são propagados aos assinantes ativos',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: db, apiService: apiService);
        addTearDown(repository.dispose);

        final errors1 = <Object>[];
        final errors2 = <Object>[];
        final gotInitial1 = Completer<void>();
        final gotInitial2 = Completer<void>();

        final sub1 = repository.watchAllDraws().listen(
          (_) {
            if (!gotInitial1.isCompleted) gotInitial1.complete();
          },
          onError: errors1.add,
        );
        final sub2 = repository.watchAllDraws().listen(
          (_) {
            if (!gotInitial2.isCompleted) gotInitial2.complete();
          },
          onError: errors2.add,
        );

        await Future.wait([gotInitial1.future, gotInitial2.future]);

        await db.customInsert(
          "INSERT INTO draws (contest_number, numbers_json, source, updated_at_iso) "
          "VALUES (9999, 'not-valid-json', 'manual', '2025-01-01T00:00:00Z')",
          updates: {db.drawsTable},
        );

        while (errors1.isEmpty || errors2.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        expect(errors1.single, isA<FormatException>());
        expect(errors2.single, isA<FormatException>());

        await sub1.cancel();
        await sub2.cancel();
      },
    );

    test('dispose é seguro e idempotente', () async {
      final apiService = LotteryApiService(
        client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
      );
      final repository = DrawRepository(db: db, apiService: apiService);

      // Garante que a subscription foi iniciada antes de descartar.
      final firstEmission = Completer<void>();
      var doneCount = 0;
      final sub = repository.watchAllDraws().listen(
        (_) {
          if (!firstEmission.isCompleted) {
            firstEmission.complete();
          }
        },
        onDone: () => doneCount++,
      );

      await firstEmission.future;

      await Future.wait([repository.dispose(), repository.dispose()]);
      await repository.dispose();

      expect(doneCount, 1);
      expect(await repository.watchAllDraws().isEmpty, isTrue);

      await sub.cancel();
    });

    test(
      'compartilha uma única query SELECT no Drift entre múltiplos ouvintes, cancela ao sair o último e reinicia ao re-assinar',
      () async {
        await db.close();
        final interceptor = _CountingQueryInterceptor();
        final spiedDb = AppDatabase.forTesting(
          NativeDatabase.memory().interceptWith(interceptor),
        );
        addTearDown(spiedDb.close);

        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: spiedDb, apiService: apiService);
        addTearDown(repository.dispose);

        final preStream = repository.watchAllDraws();
        expect(preStream.isBroadcast, isTrue);
        expect(interceptor.drawsSelectCount, 0);

        final events1 = <List<DrawResult>>[];
        final events2 = <List<DrawResult>>[];
        final events3 = <List<DrawResult>>[];
        final got1 = Completer<void>();
        final got2 = Completer<void>();
        final got3 = Completer<void>();

        final sub1 = preStream.listen((draws) {
          events1.add(draws);
          if (!got1.isCompleted) got1.complete();
        });
        final sub2 = repository.watchAllDraws().listen((draws) {
          events2.add(draws);
          if (!got2.isCompleted) got2.complete();
        });
        final sub3 = repository.watchAllDraws().listen((draws) {
          events3.add(draws);
          if (!got3.isCompleted) got3.complete();
        });

        await Future.wait([got1.future, got2.future, got3.future]);
        expect(interceptor.drawsSelectCount, 1);

        // Ouvinte tardio usa o cache sem disparar outro SELECT.
        final gotLate = Completer<void>();
        final lateEvents = <List<DrawResult>>[];
        final sub4 = repository.watchAllDraws().listen((draws) {
          lateEvents.add(draws);
          if (!gotLate.isCompleted) gotLate.complete();
        });
        await gotLate.future;
        expect(interceptor.drawsSelectCount, 1);
        expect(lateEvents.single, isEmpty);

        // Nova escrita dispara apenas 1 SELECT compartilhado para os 4 ouvintes.
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );
        while (events1.length < 2 ||
            events2.length < 2 ||
            events3.length < 2 ||
            lateEvents.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(interceptor.drawsSelectCount, 2);

        // Ao cancelar o último ouvinte, novas escritas não disparam SELECT.
        await sub1.cancel();
        await sub2.cancel();
        await sub3.cancel();
        await sub4.cancel();

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2801,
            numbers: [7, 8, 9, 10, 11, 12],
          ),
        );
        await spiedDb.customSelect('SELECT 1').get();
        expect(interceptor.drawsSelectCount, 2);

        // Novo ouvinte após cancelamento total reinicia a query (+1 SELECT).
        final restarted = await repository.watchAllDraws().first;
        expect(restarted.map((d) => d.contestNumber).toList(), [2801, 2800]);
        expect(interceptor.drawsSelectCount, 3);
      },
    );

    test(
      'dispose chamado antes de qualquer listener encerra stream obtido previamente sem abrir query',
      () async {
        await db.close();
        final interceptor = _CountingQueryInterceptor();
        final spiedDb = AppDatabase.forTesting(
          NativeDatabase.memory().interceptWith(interceptor),
        );
        addTearDown(spiedDb.close);

        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: spiedDb, apiService: apiService);

        final streamBeforeDispose = repository.watchAllDraws();
        expect(interceptor.drawsSelectCount, 0);

        await repository.dispose();
        await repository.dispose();

        expect(await streamBeforeDispose.isEmpty, isTrue);
        expect(await repository.watchAllDraws().isEmpty, isTrue);
        expect(interceptor.drawsSelectCount, 0);
      },
    );

    test(
      'encerramento do banco antes de dispose propaga onDone e limpa cache',
      () async {
        await db.close();
        final localDb = AppDatabase.forTesting(NativeDatabase.memory());
        final apiService = LotteryApiService(
          client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
        );
        final repository = DrawRepository(db: localDb, apiService: apiService);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );

        final got1 = Completer<void>();
        final got2 = Completer<void>();
        final done1 = Completer<void>();
        final done2 = Completer<void>();

        final sub1 = repository.watchAllDraws().listen(
          (_) {
            if (!got1.isCompleted) got1.complete();
          },
          onDone: () {
            if (!done1.isCompleted) done1.complete();
          },
        );
        final sub2 = repository.watchAllDraws().listen(
          (_) {
            if (!got2.isCompleted) got2.complete();
          },
          onDone: () {
            if (!done2.isCompleted) done2.complete();
          },
        );

        await Future.wait([got1.future, got2.future]);

        await localDb.close();

        await Future.wait([done1.future, done2.future]);

        // Sem cache obsoleto após fechamento do banco (antes mesmo de dispose):
        // um novo ouvinte não recebe replay do snapshot [2800].
        final afterCloseEvents = <List<DrawResult>>[];
        final afterCloseError = Completer<void>();
        final subAfterClose = repository.watchAllDraws().listen(
          afterCloseEvents.add,
          onError: (_, _) {
            if (!afterCloseError.isCompleted) afterCloseError.complete();
          },
        );
        await afterCloseError.future;
        expect(afterCloseEvents, isEmpty);

        await sub1.cancel();
        await sub2.cancel();
        await subAfterClose.cancel();
        await repository.dispose();
      },
    );
  });

  group('Upgrade manual -> oficial', () {
    test(
      'syncLatestDraw substitui manual idêntico e retorna diff sem divergência',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((request) async {
            return _jsonResponse(
              _caixaPayload(
                numero: 2850,
                dezenas: ['05', '12', '23', '34', '45', '56'],
                senaPrize: 20000000.0,
                quinaPrize: 51234.56,
                quadraPrize: 987.65,
              ),
            );
          }),
        );
        final repository = DrawRepository(db: db, apiService: apiService);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2850,
            numbers: [5, 12, 23, 34, 45, 56],
          ),
        );

        final outcome = await repository.syncLatestDraw();

        expect(outcome.replacedManualDraw, isTrue);
        expect(outcome.diff, isNotNull);
        expect(outcome.diff!.hasDivergence, isFalse);
        expect(outcome.diff!.matchingNumbers, [5, 12, 23, 34, 45, 56]);
        expect(outcome.diff!.onlyInManual, isEmpty);
        expect(outcome.diff!.onlyInOfficial, isEmpty);
        expect(outcome.draw.source, DrawSource.api);
        expect(outcome.draw.senaPrize, 20000000.0);

        final stored = await repository.getDraw(2850);
        expect(stored, isNotNull);
        expect(stored!.source, DrawSource.api);
        expect(stored.quinaPrize, 51234.56);
        expect(stored.quadraPrize, 987.65);
      },
    );

    test(
      'syncContest substitui manual divergente e retorna diff com divergência',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((request) async {
            return _jsonResponse(
              _caixaPayload(
                numero: 2850,
                dezenas: ['05', '12', '23', '34', '45', '56'],
              ),
            );
          }),
        );
        final repository = DrawRepository(db: db, apiService: apiService);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2850,
            numbers: [5, 12, 23, 34, 40, 50],
          ),
        );

        final outcome = await repository.syncContest(2850);

        expect(outcome.replacedManualDraw, isTrue);
        expect(outcome.diff, isNotNull);
        expect(outcome.diff!.hasDivergence, isTrue);
        expect(outcome.diff!.matchingNumbers, [5, 12, 23, 34]);
        expect(outcome.diff!.onlyInManual, [40, 50]);
        expect(outcome.diff!.onlyInOfficial, [45, 56]);
        expect(outcome.draw.source, DrawSource.api);

        final stored = await repository.getDraw(2850);
        expect(stored!.source, DrawSource.api);
        expect(stored.numbers, [5, 12, 23, 34, 45, 56]);
      },
    );

    test(
      'syncContest sem manual prévio retorna replacedManualDraw=false e diff=null',
      () async {
        final apiService = LotteryApiService(
          client: MockClient((request) async {
            return _jsonResponse(
              _caixaPayload(
                numero: 2852,
                dezenas: ['01', '02', '03', '04', '05', '06'],
              ),
            );
          }),
        );
        final repository = DrawRepository(db: db, apiService: apiService);

        final outcome = await repository.syncContest(2852);

        expect(outcome.replacedManualDraw, isFalse);
        expect(outcome.diff, isNull);
        expect(outcome.draw.contestNumber, 2852);
        expect(outcome.draw.source, DrawSource.api);
      },
    );
  });

  group('syncFullCompactHistory', () {
    test(
      'preserva registros existentes (oficial com rateio e manual) e insere apenas novos',
      () async {
        final client = MockClient((request) async {
          if (request.url.path.contains('/megasena/2800')) {
            return _jsonResponse(
              _caixaPayload(
                numero: 2800,
                dezenas: ['01', '02', '03', '04', '05', '06'],
                senaPrize: 99999999.0,
                quinaPrize: 77777.0,
                quadraPrize: 1234.0,
              ),
            );
          }
          if (request.url.path.endsWith('concursos.json')) {
            return _jsonResponse([
              [
                2800,
                '2025-01-01',
                [10, 20, 30, 40, 50, 60],
              ],
              [
                2801,
                '2025-01-04',
                [11, 21, 31, 41, 51, 59],
              ],
              [
                2802,
                '2025-01-07',
                [2, 12, 22, 32, 42, 52],
              ],
              [
                2803,
                '2025-01-10',
                [3, 13, 23, 33, 43, 53],
              ],
            ]);
          }
          return _jsonResponse({}, statusCode: 404);
        });

        final apiService = LotteryApiService(client: client);
        final repository = DrawRepository(db: db, apiService: apiService);

        // Oficial com rateio já existente
        await repository.syncContest(2800);

        // Manual já existente
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2801,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );

        final insertedCount = await repository.syncFullCompactHistory();
        expect(insertedCount, 2);

        final draw2800 = await repository.getDraw(2800);
        expect(draw2800!.source, DrawSource.api);
        expect(draw2800.numbers, [1, 2, 3, 4, 5, 6]);
        expect(draw2800.senaPrize, 99999999.0);
        expect(draw2800.quinaPrize, 77777.0);
        expect(draw2800.quadraPrize, 1234.0);

        final draw2801 = await repository.getDraw(2801);
        expect(draw2801!.source, DrawSource.manual);
        expect(draw2801.numbers, [1, 2, 3, 4, 5, 6]);

        final draw2802 = await repository.getDraw(2802);
        expect(draw2802!.source, DrawSource.api);
        expect(draw2802.numbers, [2, 12, 22, 32, 42, 52]);

        final draw2803 = await repository.getDraw(2803);
        expect(draw2803!.source, DrawSource.api);
        expect(draw2803.numbers, [3, 13, 23, 33, 43, 53]);

        // Segunda execução não insere nada novo
        final secondInserted = await repository.syncFullCompactHistory();
        expect(secondInserted, 0);
      },
    );
  });

  group('Multi-loteria', () {
    test(
      'persiste, consulta, observa e exclui o mesmo contestNumber em megaSena e lotofacil sem colisão',
      () async {
        final lotofacilNumbers = List<int>.generate(15, (i) => i + 1);
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/megasena/3000')) {
            return _jsonResponse(
              _caixaPayload(
                numero: 3000,
                dezenas: ['05', '12', '23', '34', '45', '56'],
              ),
            );
          }
          if (request.url.path.endsWith('/lotofacil/3000')) {
            return _jsonResponse({
              'numero': 3000,
              'dataApuracao': '10/04/2025',
              'listaDezenas': lotofacilNumbers
                  .map((n) => n.toString().padLeft(2, '0'))
                  .toList(),
              'acumulado': false,
              'listaRateioPremio': [
                {
                  'faixa': 1,
                  'descricaoFaixa': '15 acertos',
                  'numeroDeGanhadores': 2,
                  'valorPremio': 850000.0,
                },
              ],
            });
          }
          return _jsonResponse({}, statusCode: 404);
        });

        final repository = DrawRepository(
          db: db,
          apiService: LotteryApiService(client: client),
        );
        addTearDown(repository.dispose);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 3000,
            gameType: LotteryGameType.megaSena,
            numbers: [1, 2, 3, 4, 5, 6],
          ),
        );
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 3000,
            gameType: LotteryGameType.lotofacil,
            numbers: lotofacilNumbers,
          ),
        );
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 3001,
            gameType: LotteryGameType.lotofacil,
            numbers: List<int>.generate(15, (i) => i + 2),
          ),
        );

        final megaManual = await repository.getDraw(
          3000,
          gameType: LotteryGameType.megaSena,
        );
        final lotoManual = await repository.getDraw(
          3000,
          gameType: LotteryGameType.lotofacil,
        );
        expect(megaManual!.gameType, LotteryGameType.megaSena);
        expect(megaManual.numbers, [1, 2, 3, 4, 5, 6]);
        expect(lotoManual!.gameType, LotteryGameType.lotofacil);
        expect(lotoManual.numbers, lotofacilNumbers);

        final allDraws = await repository.getAllDraws();
        expect(allDraws, hasLength(3));
        expect(
          await repository.getAllDraws(gameType: LotteryGameType.megaSena),
          hasLength(1),
        );
        expect(
          await repository.getAllDraws(gameType: LotteryGameType.lotofacil),
          hasLength(2),
        );

        expect(
          (await repository
                  .watchLatestDraw(gameType: LotteryGameType.megaSena)
                  .first)!
              .contestNumber,
          3000,
        );
        expect(
          (await repository
                  .watchLatestDraw(gameType: LotteryGameType.lotofacil)
                  .first)!
              .contestNumber,
          3001,
        );

        // Excluir manual da Lotofácil 3000 não afeta Mega-Sena 3000
        expect(
          await repository.deleteManualDraw(
            3000,
            gameType: LotteryGameType.lotofacil,
          ),
          isTrue,
        );
        expect(
          await repository.getDraw(3000, gameType: LotteryGameType.lotofacil),
          isNull,
        );
        expect(
          await repository.getDraw(3000, gameType: LotteryGameType.megaSena),
          isNotNull,
        );

        // Sync oficial da Mega-Sena 3000 substitui apenas o manual da Mega-Sena 3000
        final megaSync = await repository.syncContest(
          3000,
          gameType: LotteryGameType.megaSena,
        );
        expect(megaSync.replacedManualDraw, isTrue);
        expect(megaSync.draw.gameType, LotteryGameType.megaSena);

        // Sync oficial da Lotofácil 3000 insere sem afetar Mega-Sena 3000
        final lotoSync = await repository.syncContest(
          3000,
          gameType: LotteryGameType.lotofacil,
        );
        expect(lotoSync.replacedManualDraw, isFalse);
        expect(lotoSync.draw.gameType, LotteryGameType.lotofacil);
        expect(lotoSync.draw.prizeTiers, hasLength(1));
        expect(lotoSync.draw.prizeTiers!.single.prize, 850000.0);

        final watchedLoto = await repository
            .watchDrawsFor(LotteryGameType.lotofacil)
            .first;
        expect(watchedLoto.map((d) => d.contestNumber), [3001, 3000]);
        expect(
          watchedLoto.every((d) => d.gameType == LotteryGameType.lotofacil),
          isTrue,
        );
      },
    );

    test(
      'preserva secondaryNumbers, prizeTiers e secondaryPrizeTiers na Dupla Sena',
      () async {
        final client = MockClient((request) async {
          if (request.url.path.endsWith('/duplasena/2700')) {
            return _jsonResponse({
              'numero': 2700,
              'dataApuracao': '12/04/2025',
              'listaDezenas': ['02', '10', '18', '25', '33', '44'],
              'listaDezenasSegundoSorteio': ['05', '11', '19', '27', '35', '49'],
              'acumulado': false,
              'listaRateioPremio': [
                {
                  'faixa': 1,
                  'descricaoFaixa': 'Sena (1º sorteio)',
                  'numeroDeGanhadores': 1,
                  'valorPremio': 1200000.0,
                },
                {
                  'faixa': 2,
                  'descricaoFaixa': 'Quina (1º sorteio)',
                  'numeroDeGanhadores': 12,
                  'valorPremio': 4500.0,
                },
                {
                  'faixa': 3,
                  'descricaoFaixa': 'Quadra (1º sorteio)',
                  'numeroDeGanhadores': 400,
                  'valorPremio': 120.0,
                },
                {
                  'faixa': 4,
                  'descricaoFaixa': 'Terno (1º sorteio)',
                  'numeroDeGanhadores': 6000,
                  'valorPremio': 3.5,
                },
                {
                  'faixa': 5,
                  'descricaoFaixa': 'Sena (2º sorteio)',
                  'numeroDeGanhadores': 0,
                  'valorPremio': 0.0,
                },
                {
                  'faixa': 6,
                  'descricaoFaixa': 'Quina (2º sorteio)',
                  'numeroDeGanhadores': 8,
                  'valorPremio': 5200.0,
                },
                {
                  'faixa': 7,
                  'descricaoFaixa': 'Quadra (2º sorteio)',
                  'numeroDeGanhadores': 350,
                  'valorPremio': 130.0,
                },
                {
                  'faixa': 8,
                  'descricaoFaixa': 'Terno (2º sorteio)',
                  'numeroDeGanhadores': 5500,
                  'valorPremio': 3.5,
                },
              ],
            });
          }
          return _jsonResponse({}, statusCode: 404);
        });

        final repository = DrawRepository(
          db: db,
          apiService: LotteryApiService(client: client),
        );
        addTearDown(repository.dispose);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2701,
            gameType: LotteryGameType.duplaSena,
            numbers: [1, 3, 5, 7, 9, 11],
            secondaryNumbers: [2, 4, 6, 8, 10, 12],
            prizeTiers: const [
              PrizeTierResult(
                tier: 1,
                hitCount: 6,
                label: 'Sena',
                winners: 1,
                prize: 500000.0,
              ),
            ],
            secondaryPrizeTiers: const [
              PrizeTierResult(
                tier: 1,
                hitCount: 6,
                label: 'Sena',
                winners: 0,
                prize: 0.0,
              ),
            ],
          ),
        );

        final manualSaved = await repository.getDraw(
          2701,
          gameType: LotteryGameType.duplaSena,
        );
        expect(manualSaved!.secondaryNumbers, [2, 4, 6, 8, 10, 12]);
        expect(manualSaved.prizeTiers!.single.prize, 500000.0);
        expect(manualSaved.secondaryPrizeTiers!.single.winners, 0);

        final synced = await repository.syncContest(
          2700,
          gameType: LotteryGameType.duplaSena,
        );
        expect(synced.draw.gameType, LotteryGameType.duplaSena);
        expect(synced.draw.secondaryNumbers, [5, 11, 19, 27, 35, 49]);
        expect(synced.draw.prizeTiers, hasLength(4));
        expect(synced.draw.secondaryPrizeTiers, hasLength(4));

        final stored = await repository.getDraw(
          2700,
          gameType: LotteryGameType.duplaSena,
        );
        expect(stored!.secondaryNumbers, [5, 11, 19, 27, 35, 49]);
        expect(stored.prizeTiers!.first.prize, 1200000.0);
        expect(stored.secondaryPrizeTiers![1].prize, 5200.0);
      },
    );

    test(
      'syncFullCompactHistory retorna 0 sem chamar rede para modalidades sem suporte e filtra existingNumbers por gameType',
      () async {
        var compactCalls = 0;
        final client = MockClient((request) async {
          if (request.url.path.endsWith('concursos.json')) {
            compactCalls++;
            return _jsonResponse([
              [
                2800,
                '2025-01-01',
                [10, 20, 30, 40, 50, 60],
              ],
            ]);
          }
          return _jsonResponse({}, statusCode: 404);
        });

        final repository = DrawRepository(
          db: db,
          apiService: LotteryApiService(client: client),
        );
        addTearDown(repository.dispose);

        expect(
          await repository.syncFullCompactHistory(
            gameType: LotteryGameType.lotofacil,
          ),
          0,
        );
        expect(compactCalls, 0);

        // Salva concurso 2800 na Lotofácil; não deve impedir inserir 2800 na Mega-Sena
        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 2800,
            gameType: LotteryGameType.lotofacil,
            numbers: List<int>.generate(15, (i) => i + 1),
          ),
        );

        final inserted = await repository.syncFullCompactHistory(
          gameType: LotteryGameType.megaSena,
        );
        expect(inserted, 1);
        expect(compactCalls, 1);
        expect(
          await repository.getDraw(2800, gameType: LotteryGameType.megaSena),
          isNotNull,
        );
      },
    );

    test(
      'watchDrawsFor compartilha a mesma query de watchAllDraws sem SELECT extra',
      () async {
        await db.close();
        final interceptor = _CountingQueryInterceptor();
        final spiedDb = AppDatabase.forTesting(
          NativeDatabase.memory().interceptWith(interceptor),
        );
        addTearDown(spiedDb.close);

        final repository = DrawRepository(
          db: spiedDb,
          apiService: LotteryApiService(
            client: MockClient((_) async => _jsonResponse({}, statusCode: 500)),
          ),
        );
        addTearDown(repository.dispose);

        final allEvents = <List<DrawResult>>[];
        final quinaEvents = <List<DrawResult>>[];
        final gotAll = Completer<void>();
        final gotQuina = Completer<void>();

        final subAll = repository.watchAllDraws().listen((draws) {
          allEvents.add(draws);
          if (!gotAll.isCompleted) gotAll.complete();
        });
        final subQuina = repository
            .watchDrawsFor(LotteryGameType.quina)
            .listen((draws) {
              quinaEvents.add(draws);
              if (!gotQuina.isCompleted) gotQuina.complete();
            });

        await Future.wait([gotAll.future, gotQuina.future]);
        expect(interceptor.drawsSelectCount, 1);

        await repository.saveManualDraw(
          DrawResult.manualProvisional(
            contestNumber: 6500,
            gameType: LotteryGameType.quina,
            numbers: [5, 15, 25, 35, 45],
          ),
        );
        while (allEvents.length < 2 || quinaEvents.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        expect(interceptor.drawsSelectCount, 2);
        expect(quinaEvents.last.single.gameType, LotteryGameType.quina);

        await subAll.cancel();
        await subQuina.cancel();
      },
    );
  });
}
