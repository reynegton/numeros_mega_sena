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
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';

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

  group('Suporte multi-loteria nos provedores e LotteryApiService', () {
    Map<String, dynamic> lotofacilCaixaPayload({int numero = 3360}) => {
      'numero': numero,
      'dataApuracao': '12/04/2025',
      'listaDezenas': [
        '01',
        '02',
        '04',
        '05',
        '07',
        '09',
        '11',
        '12',
        '14',
        '16',
        '18',
        '20',
        '21',
        '23',
        '25',
      ],
      'dezenasSorteadasOrdemSorteio': [
        '25',
        '01',
        '14',
        '09',
        '02',
        '18',
        '07',
        '21',
        '04',
        '12',
        '23',
        '05',
        '16',
        '11',
        '20',
      ],
      'acumulado': false,
      'listaRateioPremio': [
        {'faixa': 1, 'numeroDeGanhadores': 2, 'valorPremio': 850000.0},
        {'faixa': 2, 'numeroDeGanhadores': 310, 'valorPremio': 1420.5},
        {'faixa': 3, 'numeroDeGanhadores': 11200, 'valorPremio': 30.0},
        {'faixa': 4, 'numeroDeGanhadores': 142000, 'valorPremio': 12.0},
        {'faixa': 5, 'numeroDeGanhadores': 765000, 'valorPremio': 6.0},
      ],
      'numeroConcursoProximo': numero + 1,
      'dataProximoConcurso': '14/04/2025',
      'valorEstimadoProximoConcurso': 1700000.0,
      'valorAcumuladoProximoConcurso': 0.0,
    };

    Map<String, dynamic> quinaCaixaPayload({int numero = 6700}) => {
      'numero': numero,
      'dataApuracao': '12/04/2025',
      'listaDezenas': ['08', '19', '37', '54', '79'],
      'dezenasSorteadasOrdemSorteio': ['79', '08', '54', '19', '37'],
      'acumulado': true,
      'listaRateioPremio': [
        {'faixa': 1, 'numeroDeGanhadores': 0, 'valorPremio': 0.0},
        {'faixa': 2, 'numeroDeGanhadores': 45, 'valorPremio': 9123.45},
        {'faixa': 3, 'numeroDeGanhadores': 3800, 'valorPremio': 102.3},
        {'faixa': 4, 'numeroDeGanhadores': 91000, 'valorPremio': 4.1},
      ],
      'numeroConcursoProximo': numero + 1,
      'dataProximoConcurso': '14/04/2025',
      'valorEstimadoProximoConcurso': 4200000.0,
      'valorAcumuladoProximoConcurso': 3400000.0,
    };

    Map<String, dynamic> lotomaniaCaixaPayload({int numero = 2750}) => {
      'numero': numero,
      'dataApuracao': '11/04/2025',
      'listaDezenas': [
        '00',
        '03',
        '07',
        '11',
        '15',
        '22',
        '28',
        '31',
        '36',
        '42',
        '49',
        '53',
        '58',
        '64',
        '69',
        '74',
        '81',
        '87',
        '93',
        '99',
      ],
      'dezenasSorteadasOrdemSorteio': [
        '99',
        '00',
        '42',
        '15',
        '87',
        '03',
        '64',
        '28',
        '74',
        '11',
        '53',
        '93',
        '22',
        '81',
        '36',
        '07',
        '69',
        '49',
        '58',
        '31',
      ],
      'acumulado': false,
      'listaRateioPremio': [
        {'faixa': 1, 'numeroDeGanhadores': 1, 'valorPremio': 5100000.0},
        {'faixa': 2, 'numeroDeGanhadores': 6, 'valorPremio': 48200.0},
        {'faixa': 3, 'numeroDeGanhadores': 72, 'valorPremio': 2100.0},
        {'faixa': 4, 'numeroDeGanhadores': 430, 'valorPremio': 280.0},
        {'faixa': 5, 'numeroDeGanhadores': 2900, 'valorPremio': 42.0},
        {'faixa': 6, 'numeroDeGanhadores': 12500, 'valorPremio': 11.0},
        {'faixa': 7, 'numeroDeGanhadores': 2, 'valorPremio': 115000.0},
      ],
    };

    Map<String, dynamic> duplaSenaCaixaPayload({int numero = 2790}) => {
      'numero': numero,
      'dataApuracao': '12/04/2025',
      'listaDezenas': ['04', '13', '21', '33', '41', '50'],
      'listaDezenasSegundoSorteio': ['02', '10', '18', '29', '44', '48'],
      'dezenasSorteadasOrdemSorteio': ['50', '04', '33', '13', '41', '21'],
      'acumulado': true,
      'listaRateioPremio': [
        {'faixa': 1, 'numeroDeGanhadores': 0, 'valorPremio': 0.0},
        {'faixa': 2, 'numeroDeGanhadores': 18, 'valorPremio': 4321.0},
        {'faixa': 3, 'numeroDeGanhadores': 890, 'valorPremio': 95.5},
        {'faixa': 4, 'numeroDeGanhadores': 16400, 'valorPremio': 2.75},
        {'faixa': 5, 'numeroDeGanhadores': 1, 'valorPremio': 92000.0},
        {'faixa': 6, 'numeroDeGanhadores': 24, 'valorPremio': 2910.0},
        {'faixa': 7, 'numeroDeGanhadores': 1120, 'valorPremio': 76.0},
        {'faixa': 8, 'numeroDeGanhadores': 21000, 'valorPremio': 2.1},
      ],
    };

    test('Lotofácil: CaixaApiProvider usa URL /lotofacil e mapeia 15 dezenas e 5 faixas', () async {
      Uri? capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return _jsonResponse(lotofacilCaixaPayload());
      });

      final provider = CaixaApiProvider(client: client);
      final result = await provider.fetchLatest(
        gameType: LotteryGameType.lotofacil,
      );

      expect(
        capturedUri.toString(),
        'https://servicebus2.caixa.gov.br/portaldeloterias/api/lotofacil',
      );
      expect(result.gameType, LotteryGameType.lotofacil);
      expect(result.contestNumber, 3360);
      expect(result.numbers, [1, 2, 4, 5, 7, 9, 11, 12, 14, 16, 18, 20, 21, 23, 25]);
      expect(result.drawOrder, hasLength(15));
      expect(result.senaPrize, isNull);
      expect(result.quinaPrize, isNull);
      expect(result.quadraPrize, isNull);
      expect(result.prizeTiers, hasLength(5));
      expect(result.prizeTiers!.map((t) => t.label).toList(), [
        '15 acertos',
        '14 acertos',
        '13 acertos',
        '12 acertos',
        '11 acertos',
      ]);
      expect(result.prizeTiers![0].hitCount, 15);
      expect(result.prizeTiers![0].winners, 2);
      expect(result.prizeTiers![0].prize, 850000.0);
      expect(result.prizeTiers![4].hitCount, 11);
      expect(result.prizeTiers![4].winners, 765000);
      expect(result.prizeTiers![4].prize, 6.0);
    });

    test('Quina: Caixa e LoteriasCaixa usam URL /quina e mapeiam 5 dezenas e 4 faixas', () async {
      final urls = <String>[];
      final client = MockClient((request) async {
        urls.add(request.url.toString());
        if (request.url.host == 'servicebus2.caixa.gov.br') {
          return _jsonResponse(quinaCaixaPayload(numero: 6701));
        }
        return _jsonResponse({
          'concurso': 6702,
          'data': '14/04/2025',
          'dezenas': ['08', '19', '37', '54', '79'],
          'dezenasOrdemSorteio': ['79', '08', '54', '19', '37'],
          'acumulou': false,
          'premiacoes': [
            {'faixa': 1, 'ganhadores': 1, 'valorPremio': 1200000.0},
            {'faixa': 2, 'ganhadores': 32, 'valorPremio': 7500.0},
            {'faixa': 3, 'ganhadores': 2900, 'valorPremio': 95.0},
            {'faixa': 4, 'ganhadores': 74000, 'valorPremio': 3.8},
          ],
        });
      });

      final caixa = CaixaApiProvider(client: client);
      final loteriasCaixa = LoteriasCaixaApiProvider(client: client);

      final caixaResult = await caixa.fetchByContest(
        6701,
        gameType: LotteryGameType.quina,
      );
      final lcResult = await loteriasCaixa.fetchLatest(
        gameType: LotteryGameType.quina,
      );

      expect(urls, [
        'https://servicebus2.caixa.gov.br/portaldeloterias/api/quina/6701',
        'https://loteriascaixa-api.herokuapp.com/api/quina/latest',
      ]);
      expect(caixaResult.gameType, LotteryGameType.quina);
      expect(caixaResult.numbers, [8, 19, 37, 54, 79]);
      expect(caixaResult.prizeTiers, hasLength(4));
      expect(caixaResult.prizeTiers!.map((t) => t.label).toList(), [
        'Quina',
        'Quadra',
        'Terno',
        'Duque',
      ]);
      expect(caixaResult.prizeTiers![0].hitCount, 5);
      expect(caixaResult.prizeTiers![3].hitCount, 2);
      expect(caixaResult.senaPrize, isNull);
      expect(caixaResult.quinaPrize, isNull);

      expect(lcResult.gameType, LotteryGameType.quina);
      expect(lcResult.prizeTiers, hasLength(4));
      expect(lcResult.prizeTiers![0].winners, 1);
      expect(lcResult.prizeTiers![0].prize, 1200000.0);
    });

    test('Lotomania: aceita 20 dezenas incluindo 00 e 99 e mapeia 7 faixas incluindo 0 acertos', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.guidi.dev.br/loteria/lotomania/ultimo',
        );
        return _jsonResponse(lotomaniaCaixaPayload());
      });

      final guidi = GuidiApiProvider(client: client);
      final result = await guidi.fetchLatest(
        gameType: LotteryGameType.lotomania,
      );

      expect(result.gameType, LotteryGameType.lotomania);
      expect(result.numbers, hasLength(20));
      expect(result.numbers.first, 0);
      expect(result.numbers.last, 99);
      expect(result.drawOrder, hasLength(20));
      expect(result.drawOrder, containsAll([0, 99]));
      expect(result.prizeTiers, hasLength(7));
      expect(result.prizeTiers!.last.tier, 7);
      expect(result.prizeTiers!.last.hitCount, 0);
      expect(result.prizeTiers!.last.label, '0 acertos');
      expect(result.prizeTiers!.last.winners, 2);
      expect(result.prizeTiers!.last.prize, 115000.0);
    });

    test('Dupla Sena: separa listaDezenasSegundoSorteio e divide faixas 1..4 e 5..8', () async {
      final client = MockClient((request) async {
        if (request.url.host == 'servicebus2.caixa.gov.br') {
          expect(
            request.url.toString(),
            'https://servicebus2.caixa.gov.br/portaldeloterias/api/duplasena',
          );
          return _jsonResponse(duplaSenaCaixaPayload());
        }
        expect(
          request.url.toString(),
          'https://loteriascaixa-api.herokuapp.com/api/duplasena/2790',
        );
        return _jsonResponse({
          'concurso': 2790,
          'data': '12/04/2025',
          'dezenas': ['04', '13', '21', '33', '41', '50'],
          'dezenasSegundoSorteio': ['02', '10', '18', '29', '44', '48'],
          'dezenasOrdemSorteio': ['50', '04', '33', '13', '41', '21'],
          'acumulou': true,
          'premiacoes': [
            {'faixa': 1, 'ganhadores': 0, 'valorPremio': 0.0},
            {'faixa': 2, 'ganhadores': 18, 'valorPremio': 4321.0},
            {'faixa': 3, 'ganhadores': 890, 'valorPremio': 95.5},
            {'faixa': 4, 'ganhadores': 16400, 'valorPremio': 2.75},
            {'faixa': 5, 'ganhadores': 1, 'valorPremio': 92000.0},
            {'faixa': 6, 'ganhadores': 24, 'valorPremio': 2910.0},
            {'faixa': 7, 'ganhadores': 1120, 'valorPremio': 76.0},
            {'faixa': 8, 'ganhadores': 21000, 'valorPremio': 2.1},
          ],
        });
      });

      final caixa = CaixaApiProvider(client: client);
      final loteriasCaixa = LoteriasCaixaApiProvider(client: client);

      for (final result in [
        await caixa.fetchLatest(gameType: LotteryGameType.duplaSena),
        await loteriasCaixa.fetchByContest(
          2790,
          gameType: LotteryGameType.duplaSena,
        ),
      ]) {
        expect(result.gameType, LotteryGameType.duplaSena);
        expect(result.numbers, [4, 13, 21, 33, 41, 50]);
        expect(result.secondaryNumbers, [2, 10, 18, 29, 44, 48]);
        expect(result.drawOrder, [50, 4, 33, 13, 41, 21]);
        expect(result.senaPrize, isNull);
        expect(result.prizeTiers, hasLength(4));
        expect(result.secondaryPrizeTiers, hasLength(4));
        expect(result.prizeTiers!.map((t) => t.tier).toList(), [1, 2, 3, 4]);
        expect(
          result.secondaryPrizeTiers!.map((t) => t.tier).toList(),
          [1, 2, 3, 4],
        );
        expect(result.secondaryPrizeTiers![0].label, 'Sena');
        expect(result.secondaryPrizeTiers![0].hitCount, 6);
        expect(result.secondaryPrizeTiers![0].winners, 1);
        expect(result.secondaryPrizeTiers![0].prize, 92000.0);
        expect(result.secondaryPrizeTiers![3].label, 'Terno');
        expect(result.secondaryPrizeTiers![3].hitCount, 3);
        expect(result.secondaryPrizeTiers![3].winners, 21000);
        expect(result.secondaryPrizeTiers![3].prize, 2.1);
      }
    });

    test('ResultadoMegaProvider rejeita modalidades diferentes de Mega-Sena', () async {
      final client = MockClient((_) async => http.Response('unexpected', 500));
      final provider = ResultadoMegaProvider(client: client);

      await expectLater(
        provider.fetchLatest(gameType: LotteryGameType.lotofacil),
        throwsA(isA<UnsupportedError>()),
      );
      expect(
        () => provider.fetchByContest(100, gameType: LotteryGameType.quina),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('LotteryApiService.fetchLatest(lotofacil) não chama ResultadoMegaProvider quando os 3 primeiros falham', () async {
      final calledHosts = <String>[];
      final client = MockClient((request) async {
        calledHosts.add(request.url.host);
        return http.Response('Erro', 500);
      });

      final service = LotteryApiService(client: client);

      await expectLater(
        service.fetchLatest(gameType: LotteryGameType.lotofacil),
        throwsA(
          isA<LotteryApiException>().having(
            (e) => e.errorsByProvider.keys.toList(),
            'errorsByProvider.keys',
            ['Caixa', 'LoteriasCaixa', 'Guidi'],
          ),
        ),
      );

      expect(calledHosts, [
        'servicebus2.caixa.gov.br',
        'loteriascaixa-api.herokuapp.com',
        'api.guidi.dev.br',
      ]);
      expect(calledHosts, isNot(contains('resultadomega.com.br')));
    });

    test('LotteryApiService.fetchFullCompactHistory retorna lista vazia sem rede para modalidades sem suporte', () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('unexpected', 500);
      });

      final service = LotteryApiService(client: client);
      final history = await service.fetchFullCompactHistory(
        gameType: LotteryGameType.lotofacil,
      );

      expect(history, isEmpty);
      expect(requests, 0);
    });
  });
}
