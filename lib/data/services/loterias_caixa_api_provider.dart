import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import 'lottery_api_provider.dart';

/// Provedor de fallback usando a API `loteriascaixa-api`.
class LoteriasCaixaApiProvider implements LotteryApiProvider {
  LoteriasCaixaApiProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String baseUrl =
      'https://loteriascaixa-api.herokuapp.com/api/megasena';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'LoteriasCaixa';

  @override
  Future<DrawResult> fetchLatest() async {
    final uri = Uri.parse('$baseUrl/latest');
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseJson(json);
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
    return parseJson(json);
  }

  /// Faz o parse do payload JSON da API `loteriascaixa-api`.
  static DrawResult parseJson(Map<String, dynamic> json) {
    final contestNumber = requireIntValue(json['concurso'], 'concurso');
    final numbers = parseNumberList(json['dezenas'], 'dezenas');
    final drawOrder = parseOptionalDrawOrder(json['dezenasOrdemSorteio']);

    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;
    int? senaWinners;
    int? quinaWinners;
    int? quadraWinners;

    final premiacoes = json['premiacoes'];
    if (premiacoes is List) {
      for (final item in premiacoes) {
        if (item is! Map) continue;
        final faixa = parseIntValue(item['faixa']);
        final prize = parseDoubleValue(item['valorPremio']);
        final winners = parseIntValue(item['ganhadores']);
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
      drawDate: parseBrDate(json['data']),
      drawOrder: drawOrder,
      accumulated: parseBoolValue(json['acumulou']),
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
      senaWinners: senaWinners,
      quinaWinners: quinaWinners,
      quadraWinners: quadraWinners,
      nextContestNumber: parseIntValue(json['proximoConcurso']),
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
