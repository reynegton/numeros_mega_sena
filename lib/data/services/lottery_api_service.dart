import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';
import 'caixa_api_provider.dart';
import 'guidi_api_provider.dart';
import 'loterias_caixa_api_provider.dart';
import 'lottery_api_provider.dart';
import 'resultado_mega_provider.dart';

/// Exceção lançada quando todos os provedores de loteria da cadeia falham.
class LotteryApiException implements Exception {
  LotteryApiException({
    required this.message,
    required Map<String, Object> errorsByProvider,
  }) : errorsByProvider = Map.unmodifiable(errorsByProvider);

  /// Mensagem descritiva em português.
  final String message;

  /// Mapa de nome do provedor para o erro/exceção retornado.
  final Map<String, Object> errorsByProvider;

  @override
  String toString() {
    if (errorsByProvider.isEmpty) return message;
    final details = errorsByProvider.entries
        .map((entry) => '${entry.key}: ${entry.value}')
        .join('; ');
    return '$message ($details)';
  }
}

/// Serviço agregador de APIs públicas de loterias com fallback automático.
class LotteryApiService {
  LotteryApiService({
    http.Client? client,
    Duration timeout = const Duration(seconds: 8),
    List<LotteryApiProvider>? latestProviders,
    List<LotteryApiProvider>? contestProviders,
    ResultadoMegaProvider? compactHistoryProvider,
  }) : this._(
         ownedClient:
             client == null &&
                 (latestProviders == null ||
                     contestProviders == null ||
                     compactHistoryProvider == null)
             ? http.Client()
             : null,
         injectedClient: client,
         timeout: timeout,
         latestProviders: latestProviders,
         contestProviders: contestProviders,
         compactHistoryProvider: compactHistoryProvider,
       );

  LotteryApiService._({
    required http.Client? ownedClient,
    required http.Client? injectedClient,
    required this.timeout,
    required List<LotteryApiProvider>? latestProviders,
    required List<LotteryApiProvider>? contestProviders,
    required ResultadoMegaProvider? compactHistoryProvider,
  }) : _ownedClient = ownedClient,
       _compactHistoryProvider =
           compactHistoryProvider ??
           ResultadoMegaProvider(
             client: injectedClient ?? ownedClient,
             timeout: timeout,
           ),
       _latestProviders = List.unmodifiable(
         latestProviders ??
             _defaultLatestProviders(
               client: (injectedClient ?? ownedClient)!,
               timeout: timeout,
               resultadoMegaProvider: compactHistoryProvider,
             ),
       ),
       _contestProviders = List.unmodifiable(
         contestProviders ??
             _defaultContestProviders(
               client: (injectedClient ?? ownedClient)!,
               timeout: timeout,
             ),
       );

  final Duration timeout;
  final http.Client? _ownedClient;
  final List<LotteryApiProvider> _latestProviders;
  final List<LotteryApiProvider> _contestProviders;
  final ResultadoMegaProvider _compactHistoryProvider;

  static List<LotteryApiProvider> _defaultLatestProviders({
    required http.Client client,
    required Duration timeout,
    ResultadoMegaProvider? resultadoMegaProvider,
  }) {
    return [
      CaixaApiProvider(client: client, timeout: timeout),
      LoteriasCaixaApiProvider(client: client, timeout: timeout),
      GuidiApiProvider(client: client, timeout: timeout),
      resultadoMegaProvider ??
          ResultadoMegaProvider(client: client, timeout: timeout),
    ];
  }

  static List<LotteryApiProvider> _defaultContestProviders({
    required http.Client client,
    required Duration timeout,
  }) {
    return [
      CaixaApiProvider(client: client, timeout: timeout),
      LoteriasCaixaApiProvider(client: client, timeout: timeout),
      GuidiApiProvider(client: client, timeout: timeout),
    ];
  }

  /// Busca o último concurso tentando em ordem:
  /// Caixa -> LoteriasCaixa -> Guidi -> ResultadoMega (apenas Mega-Sena).
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final errors = <String, Object>{};
    for (final provider in _latestProviders) {
      if (provider is ResultadoMegaProvider &&
          gameType != LotteryGameType.megaSena) {
        continue;
      }
      try {
        return await provider.fetchLatest(gameType: gameType);
      } catch (error) {
        errors[provider.name] = error;
      }
    }

    throw LotteryApiException(
      message:
          'Não foi possível obter o último resultado da ${gameType.spec.displayName} em nenhum provedor disponível.',
      errorsByProvider: errors,
    );
  }

  /// Busca um concurso específico tentando em ordem:
  /// Caixa -> LoteriasCaixa -> Guidi.
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    final errors = <String, Object>{};
    for (final provider in _contestProviders) {
      if (provider is ResultadoMegaProvider &&
          gameType != LotteryGameType.megaSena) {
        continue;
      }
      try {
        return await provider.fetchByContest(
          contestNumber,
          gameType: gameType,
        );
      } catch (error) {
        errors[provider.name] = error;
      }
    }

    throw LotteryApiException(
      message:
          'Não foi possível obter o resultado do concurso $contestNumber em nenhum provedor disponível.',
      errorsByProvider: errors,
    );
  }

  /// Baixa o histórico compacto completo via ResultadoMega (`concursos.json`).
  ///
  /// Disponível apenas para modalidades cujo `spec.supportsCompactHistory` é `true`
  /// (atualmente apenas [LotteryGameType.megaSena]). Para as demais modalidades,
  /// retorna uma lista vazia sem realizar requisições de rede.
  Future<List<DrawResult>> fetchFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    if (!gameType.spec.supportsCompactHistory) {
      return Future.value(const []);
    }
    return _compactHistoryProvider.fetchAllCompactHistory();
  }

  /// Fecha o cliente HTTP interno, caso tenha sido criado por esta instância.
  void close() {
    _ownedClient?.close();
  }
}
