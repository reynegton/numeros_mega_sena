import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import 'lottery_api_provider.dart';

/// Provedor oficial da API pública de loterias da Caixa.
class CaixaApiProvider implements LotteryApiProvider {
  CaixaApiProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String baseUrl =
      'https://servicebus2.caixa.gov.br/portaldeloterias/api/megasena';

  /// Retorna a URL base da API da Caixa para [gameType].
  static String baseUrlFor(LotteryGameType gameType) =>
      'https://servicebus2.caixa.gov.br/portaldeloterias/api/${gameType.apiSlug}';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'Caixa';

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final uri = Uri.parse(baseUrlFor(gameType));
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseCaixaJson(json, gameType: gameType);
  }

  @override
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final uri = Uri.parse('${baseUrlFor(gameType)}/$contestNumber');
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseCaixaJson(json, gameType: gameType);
  }

  /// Faz o parse do payload JSON da API da Caixa (também usado pelo espelho Guidi).
  static DrawResult parseCaixaJson(
    Map<String, dynamic> json, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final contestNumber = requireIntValue(json['numero'], 'numero');
    final numbers = parseNumberList(json['listaDezenas'], 'listaDezenas');
    final secondaryNumbers = gameType.spec.hasSecondaryDraw
        ? parseOptionalNumberList(
            json['listaDezenasSegundoSorteio'],
            'listaDezenasSegundoSorteio',
          )
        : null;
    final drawOrder = parseOptionalDrawOrder(
      json['dezenasSorteadasOrdemSorteio'],
      gameType: gameType,
    );

    final parsedTiers = parsePrizeTiers(
      json['listaRateioPremio'],
      gameType: gameType,
      winnersKey: 'numeroDeGanhadores',
    );

    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.api,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
      drawDate: parseBrDate(json['dataApuracao']),
      drawOrder: drawOrder,
      accumulated: parseBoolValue(json['acumulado']),
      senaPrize: parsedTiers.senaPrize,
      quinaPrize: parsedTiers.quinaPrize,
      quadraPrize: parsedTiers.quadraPrize,
      senaWinners: parsedTiers.senaWinners,
      quinaWinners: parsedTiers.quinaWinners,
      quadraWinners: parsedTiers.quadraWinners,
      prizeTiers: parsedTiers.prizeTiers,
      secondaryPrizeTiers: parsedTiers.secondaryPrizeTiers,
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
