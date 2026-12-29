import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mega_sena_conferencia/data/services/caixa_api_provider.dart';
import 'package:mega_sena_conferencia/data/services/guidi_api_provider.dart';
import 'package:mega_sena_conferencia/data/services/loterias_caixa_api_provider.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_provider.dart';
import 'package:mega_sena_conferencia/data/services/lottery_api_service.dart';
import 'package:mega_sena_conferencia/data/services/resultado_mega_provider.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';

class _SpyHttpClient extends http.BaseClient {
  int closeCount = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw UnimplementedError();
  }

  @override
  void close() {
    closeCount++;
    super.close();
  }
}

Map<String, dynamic> _sampleCaixaPayload({int numero = 2850}) => {
  'numero': numero,
  'dataApuracao': '10/04/2025',
  'listaDezenas': ['05', '12', '23', '34', '45', '56'],
  'dezenasSorteadasOrdemSorteio': ['56', '12', '45', '05', '34', '23'],
  'acumulado': true,
  'listaRateioPremio': [
    {'faixa': 1, 'numeroDeGanhadores': 0, 'valorPremio': 0.0},
    {'faixa': 2, 'numeroDeGanhadores': 42, 'valorPremio': 51234.56},
    {'faixa': 3, 'numeroDeGanhadores': 3210, 'valorPremio': 987.65},
  ],
  'numeroConcursoProximo': numero + 1,
  'dataProximoConcurso': '12/04/2025',
  'valorEstimadoProximoConcurso': 38000000.0,
  'valorAcumuladoProximoConcurso': 32100000.0,
};

Map<String, dynamic> _sampleLoteriasCaixaPayload({int concurso = 2850}) => {
  'concurso': concurso,
  'data': '10/04/2025',
  'dezenas': ['05', '12', '23', '34', '45', '56'],
  'dezenasOrdemSorteio': ['56', '12', '45', '05', '34', '23'],
  'acumulou': false,
  'premiacoes': [
    {'faixa': 1, 'ganhadores': 1, 'valorPremio': 45000000.0},
    {'faixa': 2, 'ganhadores': 55, 'valorPremio': 40123.45},
    {'faixa': 3, 'ganhadores': 4100, 'valorPremio': 812.34},
  ],
  'proximoConcurso': concurso + 1,
  'dataProximoConcurso': '12/04/2025',
  'valorEstimadoProximoConcurso': 3500000.0,
  'valorAcumuladoProximoConcurso': 0.0,
};

Map<String, dynamic> _sampleResultadoMegaLatestPayload() => {
  'concurso': 2850,
  'data': '2025-04-10',
  'dezenas': [5, 12, 23, 34, 45, 56],
  'ordemSorteio': [56, 12, 45, 5, 34, 23],
  'acumulado': true,
  'premios': {
    '6': {'ganhadores': 0, 'rateio': 0},
    '5': {'ganhadores': 42, 'rateio': 51234.56},
    '4': {'ganhadores': 3210, 'rateio': 987.65},
  },
  'acumuladoProximo': 32100000.0,
  'estimativaProximo': 38000000.0,
};

http.Response _jsonResponse(Object payload, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(payload),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  group('Providers individuais', () {
    test('CaixaApiProvider faz parse do último concurso e envia headers', () async {
      http.Request? capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return _jsonResponse(_sampleCaixaPayload());
      });

      final provider = CaixaApiProvider(client: client);
      final result = await provider.fetchLatest();

      expect(
        capturedRequest?.url.toString(),
        'https://servicebus2.caixa.gov.br/portaldeloterias/api/megasena',
      );
      expect(capturedRequest?.headers['User-Agent'], 'Mozilla/5.0');
      expect(capturedRequest?.headers['Accept'], 'application/json');
      expect(result.contestNumber, 2850);
      expect(result.source, DrawSource.api);
      expect(result.drawDate, DateTime(2025, 4, 10));
      expect(result.numbers, [5, 12, 23, 34, 45, 56]);
      expect(result.drawOrder, [56, 12, 45, 5, 34, 23]);
      expect(result.accumulated, isTrue);
      expect(result.senaWinners, 0);
      expect(result.senaPrize, 0.0);
      expect(result.quinaWinners, 42);
      expect(result.quinaPrize, 51234.56);
      expect(result.quadraWinners, 3210);
      expect(result.quadraPrize, 987.65);
      expect(result.nextContestNumber, 2851);
      expect(result.nextDrawDate, DateTime(2025, 4, 12));
      expect(result.estimatedNextPrize, 38000000.0);
      expect(result.accumulatedNextPrize, 32100000.0);
    });

    test('CaixaApiProvider consulta concurso específico', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://servicebus2.caixa.gov.br/portaldeloterias/api/megasena/2500',
        );
        return _jsonResponse(_sampleCaixaPayload(numero: 2500));
      });

      final provider = CaixaApiProvider(client: client);
      final result = await provider.fetchByContest(2500);

      expect(result.contestNumber, 2500);
      expect(result.source, DrawSource.api);
    });

    test('LoteriasCaixaApiProvider faz parse completo', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/latest')) {
          return _jsonResponse(_sampleLoteriasCaixaPayload());
        }
        return _jsonResponse(_sampleLoteriasCaixaPayload(concurso: 2400));
      });

      final provider = LoteriasCaixaApiProvider(client: client);
      final latest = await provider.fetchLatest();
      final contest = await provider.fetchByContest(2400);

      expect(latest.contestNumber, 2850);
      expect(latest.source, DrawSource.api);
      expect(latest.drawDate, DateTime(2025, 4, 10));
      expect(latest.accumulated, isFalse);
      expect(latest.senaWinners, 1);
      expect(latest.senaPrize, 45000000.0);
      expect(latest.quinaWinners, 55);
      expect(latest.quinaPrize, 40123.45);
      expect(latest.quadraWinners, 4100);
      expect(latest.quadraPrize, 812.34);
      expect(latest.nextContestNumber, 2851);
      expect(latest.nextDrawDate, DateTime(2025, 4, 12));
      expect(latest.estimatedNextPrize, 3500000.0);
      expect(latest.accumulatedNextPrize, 0.0);
      expect(contest.contestNumber, 2400);
    });

    test('GuidiApiProvider reutiliza parse da Caixa', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/ultimo')) {
          return _jsonResponse(_sampleCaixaPayload(numero: 2850));
        }
        expect(
          request.url.toString(),
          'https://api.guidi.dev.br/loteria/megasena/2800',
        );
        return _jsonResponse(_sampleCaixaPayload(numero: 2800));
      });

      final provider = GuidiApiProvider(client: client);
      final latest = await provider.fetchLatest();
      final contest = await provider.fetchByContest(2800);

      expect(latest.contestNumber, 2850);
      expect(latest.source, DrawSource.api);
      expect(latest.quinaWinners, 42);
      expect(contest.contestNumber, 2800);
    });

    test('ResultadoMegaProvider faz parse de ultimo.json e concursos.json', () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/ultimo.json')) {
          return _jsonResponse(_sampleResultadoMegaLatestPayload());
        }
        if (request.url.path.endsWith('/concursos.json')) {
          return _jsonResponse([
            [
              1,
              '1996-03-11',
              [4, 5, 30, 33, 41, 52],
            ],
            [
              2,
              '1996-03-18',
              [9, 37, 39, 41, 43, 49],
            ],
          ]);
        }
        return _jsonResponse({}, statusCode: 404);
      });

      final provider = ResultadoMegaProvider(client: client);
      final latest = await provider.fetchLatest();

      expect(latest.contestNumber, 2850);
      expect(latest.source, DrawSource.api);
      expect(latest.drawDate, DateTime(2025, 4, 10));
      expect(latest.numbers, [5, 12, 23, 34, 45, 56]);
      expect(latest.drawOrder, [56, 12, 45, 5, 34, 23]);
      expect(latest.accumulated, isTrue);
      expect(latest.senaWinners, 0);
      expect(latest.quinaWinners, 42);
      expect(latest.quinaPrize, 51234.56);
      expect(latest.quadraWinners, 3210);
      expect(latest.quadraPrize, 987.65);
      expect(latest.accumulatedNextPrize, 32100000.0);
      expect(latest.estimatedNextPrize, 38000000.0);

      expect(
        () => provider.fetchByContest(2850),
        throwsA(isA<UnsupportedError>()),
      );

      final history = await provider.fetchAllCompactHistory();
      expect(history, hasLength(2));
      expect(history[0].contestNumber, 1);
      expect(history[0].drawDate, DateTime(1996, 3, 11));
      expect(history[0].numbers, [4, 5, 30, 33, 41, 52]);
      expect(history[0].source, DrawSource.api);
      expect(history[0].hasPrizeBreakdown, isFalse);
      expect(history[1].contestNumber, 2);
      expect(history[1].drawDate, DateTime(1996, 3, 18));
      expect(history[1].numbers, [9, 37, 39, 41, 43, 49]);
    });
  });

  group('LotteryApiService fallback e erros', () {
    test('fetchLatest faz fallback quando Caixa retorna 403 e LoteriasCaixa falha', () async {
      final calledHosts = <String>[];
      final client = MockClient((request) async {
        calledHosts.add(request.url.host);
        if (request.url.host == 'servicebus2.caixa.gov.br') {
          return http.Response('Forbidden', 403);
        }
        if (request.url.host == 'loteriascaixa-api.herokuapp.com') {
          throw Exception('Timeout simulado');
        }
        if (request.url.host == 'api.guidi.dev.br') {
          return _jsonResponse(_sampleCaixaPayload(numero: 2850));
        }
        return http.Response('Unexpected', 500);
      });

      final service = LotteryApiService(client: client);
      final result = await service.fetchLatest();

      expect(result.contestNumber, 2850);
      expect(calledHosts, [
        'servicebus2.caixa.gov.br',
        'loteriascaixa-api.herokuapp.com',
        'api.guidi.dev.br',
      ]);
    });

    test('fetchLatest chega ao ResultadoMega quando os 3 primeiros falham', () async {
      final calledHosts = <String>[];
      final client = MockClient((request) async {
        calledHosts.add(request.url.host);
        if (request.url.host == 'resultadomega.com.br') {
          return _jsonResponse(_sampleResultadoMegaLatestPayload());
        }
        return http.Response('Erro', 500);
      });

      final service = LotteryApiService(client: client);
      final result = await service.fetchLatest();

      expect(result.contestNumber, 2850);
      expect(calledHosts, [
        'servicebus2.caixa.gov.br',
        'loteriascaixa-api.herokuapp.com',
        'api.guidi.dev.br',
        'resultadomega.com.br',
      ]);
    });

    test('fetchByContest tenta Caixa -> LoteriasCaixa -> Guidi', () async {
      final calledHosts = <String>[];
      final client = MockClient((request) async {
        calledHosts.add(request.url.host);
        if (request.url.host == 'servicebus2.caixa.gov.br') {
          return http.Response('Blocked', 403);
        }
        if (request.url.host == 'loteriascaixa-api.herokuapp.com') {
          return _jsonResponse(_sampleLoteriasCaixaPayload(concurso: 2777));
        }
        return http.Response('Unexpected', 500);
      });

      final service = LotteryApiService(client: client);
      final result = await service.fetchByContest(2777);

      expect(result.contestNumber, 2777);
      expect(calledHosts, [
        'servicebus2.caixa.gov.br',
        'loteriascaixa-api.herokuapp.com',
      ]);
    });

    test('fetchLatest lança LotteryApiException quando todas as APIs falham', () async {
      final client = MockClient((request) async {
        return http.Response('Server Error', 500);
      });

      final service = LotteryApiService(client: client);

      await expectLater(
        service.fetchLatest(),
        throwsA(
          isA<LotteryApiException>()
              .having(
                (e) => e.errorsByProvider.keys.toList(),
                'errorsByProvider.keys',
                ['Caixa', 'LoteriasCaixa', 'Guidi', 'ResultadoMega'],
              )
              .having(
                (e) => e.message,
                'message',
                contains('Não foi possível obter'),
              ),
        ),
      );
    });

    test('fetchByContest lança LotteryApiException quando Caixa/LoteriasCaixa/Guidi falham', () async {
      final client = MockClient((request) async {
        return http.Response('Forbidden', 403);
      });

      final service = LotteryApiService(client: client);

      await expectLater(
        service.fetchByContest(2850),
        throwsA(
          isA<LotteryApiException>().having(
            (e) => e.errorsByProvider.keys.toList(),
            'errorsByProvider.keys',
            ['Caixa', 'LoteriasCaixa', 'Guidi'],
          ),
        ),
      );
    });

    test('fetchFullCompactHistory delega ao ResultadoMegaProvider', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://resultadomega.com.br/api/concursos.json',
        );
        return _jsonResponse([
          [
            1,
            '1996-03-11',
            [4, 5, 30, 33, 41, 52],
          ],
        ]);
      });

      final service = LotteryApiService(client: client);
      final history = await service.fetchFullCompactHistory();

      expect(history, hasLength(1));
      expect(history.first.contestNumber, 1);
      expect(history.first.numbers, [4, 5, 30, 33, 41, 52]);
    });
  });

  group('Helpers de parse', () {
    test('parseBrDate e parseIsoDate validam datas corretamente', () {
      expect(parseBrDate('10/04/2025'), DateTime(2025, 4, 10));
      expect(parseBrDate('31/02/2025'), isNull);
      expect(parseBrDate(''), isNull);
      expect(parseIsoDate('1996-03-11'), DateTime(1996, 3, 11));
      expect(parseIsoDate('2025-02-30'), isNull);
      expect(parseIsoDate(null), isNull);
    });
  });

  group('LotteryApiService.close', () {
    test('não fecha o client externo quando injetado', () {
      final spyClient = _SpyHttpClient();
      final service = LotteryApiService(client: spyClient);

      service.close();
      service.close();

      expect(spyClient.closeCount, 0);
    });

    test('cria exatamente 1 client interno e o fecha ao chamar close()', () {
      var createdClients = 0;
      late _SpyHttpClient spyClient;

      final service = http.runWithClient(
        () => LotteryApiService(),
        () {
          createdClients++;
          spyClient = _SpyHttpClient();
          return spyClient;
        },
      );

      expect(createdClients, 1);
      expect(spyClient.closeCount, 0);

      service.close();
      expect(spyClient.closeCount, 1);

      expect(() => service.close(), returnsNormally);
    });

    test('não cria client interno quando todos os provedores são customizados', () {
      final externalClient = _SpyHttpClient();
      final customProvider = CaixaApiProvider(client: externalClient);
      final customCompact = ResultadoMegaProvider(client: externalClient);

      var createdClients = 0;
      final service = http.runWithClient(
        () => LotteryApiService(
          latestProviders: [customProvider],
          contestProviders: [customProvider],
          compactHistoryProvider: customCompact,
        ),
        () {
          createdClients++;
          return _SpyHttpClient();
        },
      );

      expect(createdClients, 0);
      expect(() => service.close(), returnsNormally);
      expect(externalClient.closeCount, 0);
    });

    test('fecha o client interno real sem erro e com segurança quando chamado repetidas vezes', () {
      final service = LotteryApiService();

      expect(() => service.close(), returnsNormally);
      expect(() => service.close(), returnsNormally);
    });
  });
}
