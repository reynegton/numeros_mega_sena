import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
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

/// Serviço agregador de APIs públicas da Mega-Sena com fallback automático.
class LotteryApiService {
  LotteryApiService({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
    List<LotteryApiProvider>? latestProviders,
    List<LotteryApiProvider>? contestProviders,
    ResultadoMegaProvider? compactHistoryProvider,
  }) : _compactHistoryProvider =
           compactHistoryProvider ??
           ResultadoMegaProvider(client: client, timeout: timeout),
       _latestProviders = List.unmodifiable(
         latestProviders ??
             _defaultLatestProviders(
               client: client,
               timeout: timeout,
               resultadoMegaProvider: compactHistoryProvider,
             ),
       ),
       _contestProviders = List.unmodifiable(
         contestProviders ??
             _defaultContestProviders(client: client, timeout: timeout),
       );

  final Duration timeout;
  final List<LotteryApiProvider> _latestProviders;
  final List<LotteryApiProvider> _contestProviders;
  final ResultadoMegaProvider _compactHistoryProvider;

  static List<LotteryApiProvider> _defaultLatestProviders({
    http.Client? client,
    required Duration timeout,
    ResultadoMegaProvider? resultadoMegaProvider,
  }) {
    final sharedClient = client ?? http.Client();
    return [
      CaixaApiProvider(client: sharedClient, timeout: timeout),
      LoteriasCaixaApiProvider(client: sharedClient, timeout: timeout),
      GuidiApiProvider(client: sharedClient, timeout: timeout),
      resultadoMegaProvider ??
          ResultadoMegaProvider(client: sharedClient, timeout: timeout),
    ];
  }

  static List<LotteryApiProvider> _defaultContestProviders({
    http.Client? client,
    required Duration timeout,
  }) {
    final sharedClient = client ?? http.Client();
    return [
      CaixaApiProvider(client: sharedClient, timeout: timeout),
      LoteriasCaixaApiProvider(client: sharedClient, timeout: timeout),
      GuidiApiProvider(client: sharedClient, timeout: timeout),
    ];
  }

  /// Busca o último concurso tentando em ordem:
  /// Caixa -> LoteriasCaixa -> Guidi -> ResultadoMega.
  Future<DrawResult> fetchLatest() async {
    final errors = <String, Object>{};
    for (final provider in _latestProviders) {
      try {
        return await provider.fetchLatest();
      } catch (error) {
        errors[provider.name] = error;
      }
    }

    throw LotteryApiException(
      message:
          'Não foi possível obter o último resultado da Mega-Sena em nenhum provedor disponível.',
      errorsByProvider: errors,
    );
  }

  /// Busca um concurso específico tentando em ordem:
  /// Caixa -> LoteriasCaixa -> Guidi.
  Future<DrawResult> fetchByContest(int contestNumber) async {
    final errors = <String, Object>{};
    for (final provider in _contestProviders) {
      try {
        return await provider.fetchByContest(contestNumber);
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
  Future<List<DrawResult>> fetchFullCompactHistory() {
    return _compactHistoryProvider.fetchAllCompactHistory();
  }
}
