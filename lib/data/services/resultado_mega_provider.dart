import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import 'lottery_api_provider.dart';

/// Provedor de fallback e histórico compacto via `resultadomega.com.br`.
class ResultadoMegaProvider implements LotteryApiProvider {
  ResultadoMegaProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String latestUrl = 'https://resultadomega.com.br/api/ultimo.json';
  static const String compactHistoryUrl =
      'https://resultadomega.com.br/api/concursos.json';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'ResultadoMega';

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    if (gameType != LotteryGameType.megaSena) {
      throw UnsupportedError(
        'ResultadoMegaProvider suporta apenas Mega-Sena.',
      );
    }
    final uri = Uri.parse(latestUrl);
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseLatestJson(json);
  }

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    if (gameType != LotteryGameType.megaSena) {
      throw UnsupportedError(
        'ResultadoMegaProvider suporta apenas Mega-Sena.',
      );
    }
    throw UnsupportedError(
      'ResultadoMega não suporta consulta por concurso específico ($contestNumber).',
    );
  }

  /// Baixa o histórico compacto de concursos (`[[concurso, data, [dezenas]], ...]`).
  Future<List<DrawResult>> fetchAllCompactHistory() async {
    final uri = Uri.parse(compactHistoryUrl);
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final decoded = decodeLotteryJson(response, providerName: name, uri: uri);
    return parseCompactHistoryJson(decoded);
  }

  /// Faz o parse de `ultimo.json` do ResultadoMega.
  static DrawResult parseLatestJson(Map<String, dynamic> json) {
    final contestNumber = requireIntValue(json['concurso'], 'concurso');
    final numbers = parseNumberList(json['dezenas'], 'dezenas');
    final drawOrder = parseOptionalDrawOrder(json['ordemSorteio']);

    double? senaPrize;
    double? quinaPrize;
    double? quadraPrize;
    int? senaWinners;
    int? quinaWinners;
    int? quadraWinners;

    final premios = json['premios'];
    if (premios is Map) {
      final sena = premios['6'];
      if (sena is Map) {
        senaWinners = parseIntValue(sena['ganhadores']);
        senaPrize = parseDoubleValue(sena['rateio']);
      }
      final quina = premios['5'];
      if (quina is Map) {
        quinaWinners = parseIntValue(quina['ganhadores']);
        quinaPrize = parseDoubleValue(quina['rateio']);
      }
      final quadra = premios['4'];
      if (quadra is Map) {
        quadraWinners = parseIntValue(quadra['ganhadores']);
        quadraPrize = parseDoubleValue(quadra['rateio']);
      }
    }

    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.api,
      drawDate: parseIsoDate(json['data']),
      drawOrder: drawOrder,
      accumulated: parseBoolValue(json['acumulado']),
      senaPrize: senaPrize,
      quinaPrize: quinaPrize,
      quadraPrize: quadraPrize,
      senaWinners: senaWinners,
      quinaWinners: quinaWinners,
      quadraWinners: quadraWinners,
      estimatedNextPrize: parseDoubleValue(json['estimativaProximo']),
      accumulatedNextPrize: parseDoubleValue(json['acumuladoProximo']),
    );
  }

  /// Faz o parse do array compacto `concursos.json` sem rateio.
  static List<DrawResult> parseCompactHistoryJson(dynamic decoded) {
    if (decoded is! List) {
      throw const FormatException(
        'Resposta inválida de ResultadoMega: esperado array JSON em concursos.json.',
      );
    }

    final results = <DrawResult>[];
    for (final entry in decoded) {
      if (entry is! List || entry.length < 3) {
        throw FormatException(
          'Entrada inválida em concursos.json: esperado [concurso, data, dezenas], recebido $entry.',
        );
      }

      final contestNumber = requireIntValue(entry[0], 'concurso');
      final drawDate = parseIsoDate(entry[1]);
      final numbers = parseNumberList(entry[2], 'dezenas');

      results.add(
        DrawResult(
          contestNumber: contestNumber,
          numbers: numbers,
          source: DrawSource.api,
          drawDate: drawDate,
        ),
      );
    }

    return results;
  }
}
