import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import 'lottery_api_provider.dart';

/// Provedor de fallback usando a API `loteriascaixa-api`.
class LoteriasCaixaApiProvider implements LotteryApiProvider {
  LoteriasCaixaApiProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String baseUrl =
      'https://loteriascaixa-api.herokuapp.com/api/megasena';

  /// Retorna a URL base da API `loteriascaixa-api` para [gameType].
  static String baseUrlFor(LotteryGameType gameType) =>
      'https://loteriascaixa-api.herokuapp.com/api/${gameType.apiSlug}';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'LoteriasCaixa';

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final uri = Uri.parse('${baseUrlFor(gameType)}/latest');
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return parseJson(json, gameType: gameType);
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
    return parseJson(json, gameType: gameType);
  }

  /// Faz o parse do payload JSON da API `loteriascaixa-api`.
  static DrawResult parseJson(
    Map<String, dynamic> json, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final contestNumber = requireIntValue(json['concurso'], 'concurso');
    final numbers = parseNumberList(json['dezenas'], 'dezenas');
    final hasDezenasSegundoSorteio = json['dezenasSegundoSorteio'] != null;
    final rawSecondary = hasDezenasSegundoSorteio
        ? json['dezenasSegundoSorteio']
        : json['listaDezenasSegundoSorteio'];
    final secondaryNumbers = gameType.spec.hasSecondaryDraw
        ? parseOptionalNumberList(
            rawSecondary,
            hasDezenasSegundoSorteio
                ? 'dezenasSegundoSorteio'
                : 'listaDezenasSegundoSorteio',
          )
        : null;
    final drawOrder = parseOptionalDrawOrder(
      json['dezenasOrdemSorteio'] ?? json['dezenasSorteadasOrdemSorteio'],
      gameType: gameType,
    );

    final parsedTiers = parsePrizeTiers(
      json['premiacoes'],
      gameType: gameType,
      winnersKey: 'ganhadores',
    );

    return DrawResult(
      contestNumber: contestNumber,
      numbers: numbers,
      source: DrawSource.api,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
      drawDate: parseBrDate(json['data']),
      drawOrder: drawOrder,
      accumulated: parseBoolValue(json['acumulou']),
      senaPrize: parsedTiers.senaPrize,
      quinaPrize: parsedTiers.quinaPrize,
      quadraPrize: parsedTiers.quadraPrize,
      senaWinners: parsedTiers.senaWinners,
      quinaWinners: parsedTiers.quinaWinners,
      quadraWinners: parsedTiers.quadraWinners,
      prizeTiers: parsedTiers.prizeTiers,
      secondaryPrizeTiers: parsedTiers.secondaryPrizeTiers,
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
