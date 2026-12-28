import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import 'lottery_api_provider.dart';

/// Provedor oficial da API pública de loterias da Caixa.
class CaixaApiProvider implements LotteryApiProvider {
  CaixaApiProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String baseUrl =
      'https://servicebus2.caixa.gov.br/portaldeloterias/api/megasena';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'Caixa';

  @override
  Future<DrawResult> fetchLatest() async {
    final uri = Uri.parse(baseUrl);
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseCaixaJson(json);
  }

  @override
  Future<DrawResult> fetchByContest(int contestNumber) async {
    final uri = Uri.parse('$baseUrl/$contestNumber');
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseCaixaJson(json);
  }

  /// Faz o parse do payload JSON da API da Caixa (também usado pelo espelho Guidi).
  static DrawResult parseCaixaJson(Map<String, dynamic> json) {
    final contestNumber = requireIntValue(json['numero'], 'numero');
    final numbers = parseNumberList(json['listaDezenas'], 'listaDezenas');
    final drawOrder = parseOptionalDrawOrder(
      json['dezenasSorteadasOrdemSorteio'],
    );

    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;
    int? senaWinners;
    int? quinaWinners;
    int? quadraWinners;

    final rateios = json['listaRateioPremio'];
    if (rateios is List) {
      for (final item in rateios) {
        if (item is! Map) continue;
        final faixa = parseIntValue(item['faixa']);
        final prize = parseDoubleValue(item['valorPremio']);
        final winners = parseIntValue(item['numeroDeGanhadores']);
        switch (faixa) {
          case 1:
            senaPrize = prize;
            senaWinners = winners;
          case 2:
            quinaPrize = prize;
            quinaWinners = winners;
          case 3:
            quadraPrize = prize;
            quadraWinners = winners;
        }
      }
    }

    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.api,
      drawDate: parseBrDate(json['dataApuracao']),
      drawOrder: drawOrder,
      accumulated: parseBoolValue(json['acumulado']),
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
      senaWinners: senaWinners,
      quinaWinners: quinaWinners,
      quadraWinners: quadraWinners,
      nextContestNumber: parseIntValue(json['numeroConcursoProximo']),
      nextDrawDate: parseBrDate(json['dataProximoConcurso']),
      estimatedNextPrize: parseDoubleValue(
        json['valorEstimadoProximoConcurso'],
      ),
      accumulatedNextPrize: parseDoubleValue(
        json['valorAcumuladoProximoConcurso'],
      ),
    );
  }
}
