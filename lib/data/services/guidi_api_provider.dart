import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import 'caixa_api_provider.dart';
import 'lottery_api_provider.dart';

/// Provedor de fallback usando o espelho `api.guidi.dev.br` (formato Caixa).
class GuidiApiProvider implements LotteryApiProvider {
  GuidiApiProvider({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client();

  static const String baseUrl = 'https://api.guidi.dev.br/loteria/megasena';

  /// Retorna a URL base do espelho Guidi para [gameType].
  static String baseUrlFor(LotteryGameType gameType) =>
      'https://api.guidi.dev.br/loteria/${gameType.apiSlug}';

  final http.Client _client;
  final Duration timeout;

  @override
  String get name => 'Guidi';

  @override
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final uri = Uri.parse('${baseUrlFor(gameType)}/ultimo');
    final response = await getLotteryResponse(
      _client,
      uri,
      timeout: timeout,
      headers: defaultLotteryHeaders,
    );
    final json = decodeLotteryJsonMap(response, providerName: name, uri: uri);
    return CaixaApiProvider.parseCaixaJson(json, gameType: gameType);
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
    return CaixaApiProvider.parseCaixaJson(json, gameType: gameType);
  }
}
