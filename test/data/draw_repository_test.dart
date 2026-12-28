import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';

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
}
