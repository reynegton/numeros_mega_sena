import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';

/// Headers padrão enviados nas requisições às APIs públicas de loterias.
const Map<String, String> defaultLotteryHeaders = {
  'User-Agent': 'Mozilla/5.0',
  'Accept': 'application/json',
};

/// Contrato comum para provedores de resultados da Mega-Sena.
abstract class LotteryApiProvider {
  /// Nome legível do provedor (usado em logs e erros de fallback).
  String get name;

  /// Busca o último concurso disponível no provedor.
  Future<DrawResult> fetchLatest();

  /// Busca um concurso específico pelo número.
  Future<DrawResult> fetchByContest(int contestNumber);
}

/// Exceção lançada quando um provedor retorna status HTTP diferente de 200.
class LotteryApiHttpException implements Exception {
  const LotteryApiHttpException({
    required this.providerName,
    required this.statusCode,
    required this.uri,
  });

  final String providerName;
  final int statusCode;
  final Uri uri;

  @override
  String toString() =>
      'LotteryApiHttpException($providerName): HTTP $statusCode em $uri';
}

/// Executa uma requisição GET com timeout e headers padrão.
Future<http.Response> getLotteryResponse(
  http.Client client,
  Uri uri, {
  required Duration timeout,
  Map<String, String> headers = defaultLotteryHeaders,
}) {
  return client.get(uri, headers: headers).timeout(timeout);
}

/// Valida status HTTP 200 e decodifica o corpo UTF-8 como JSON genérico.
dynamic decodeLotteryJson(
  http.Response response, {
  required String providerName,
  required Uri uri,
}) {
  if (response.statusCode != 200) {
    throw LotteryApiHttpException(
      providerName: providerName,
      statusCode: response.statusCode,
      uri: uri,
    );
  }
  final decoded = jsonDecode(utf8.decode(response.bodyBytes));
  return decoded;
}

/// Valida status HTTP 200 e decodifica o corpo UTF-8 como objeto JSON.
Map<String, dynamic> decodeLotteryJsonMap(
  http.Response response, {
  required String providerName,
  required Uri uri,
}) {
  final decoded = decodeLotteryJson(
    response,
    providerName: providerName,
    uri: uri,
  );
  if (decoded is! Map<String, dynamic>) {
    throw FormatException(
      'Resposta inválida de $providerName: esperado objeto JSON.',
    );
  }
  return decoded;
}

/// Converte uma data no formato brasileiro `dd/MM/yyyy` para [DateTime].
DateTime? parseBrDate(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;

  final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(trimmed);
  if (match == null) return null;

  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);

  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

/// Converte uma data no formato ISO `yyyy-MM-dd` (ou prefixo ISO-8601).
DateTime? parseIsoDate(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;

  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
  if (match == null) return null;

  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);

  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

/// Converte `int`, `num` ou `String` numérica para `int?`.
int? parseIntValue(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
  }
  return null;
}

/// Converte um campo obrigatório para `int`, lançando [FormatException] se inválido.
int requireIntValue(Object? value, String fieldName) {
  final parsed = parseIntValue(value);
  if (parsed == null) {
    throw FormatException('Campo inteiro obrigatório inválido: $fieldName.');
  }
  return parsed;
}

/// Converte `double`, `int`, `num` ou `String` numérica para `double?`.
double? parseDoubleValue(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    var trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains(',') && trimmed.contains('.')) {
      trimmed = trimmed.replaceAll('.', '').replaceAll(',', '.');
    } else if (trimmed.contains(',')) {
      trimmed = trimmed.replaceAll(',', '.');
    }
    return double.tryParse(trimmed);
  }
  return null;
}

/// Converte `bool` ou `String` (`true`/`false`) para `bool?`.
bool? parseBoolValue(Object? value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is String) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'true') return true;
    if (normalized == 'false') return false;
  }
  return null;
}

/// Converte uma lista JSON de inteiros/strings numéricas para `List<int>`.
List<int> parseNumberList(Object? value, String fieldName) {
  if (value is! List) {
    throw FormatException('Lista de dezenas inválida em $fieldName.');
  }
  final result = <int>[];
  for (final item in value) {
    final parsed = parseIntValue(item);
    if (parsed == null) {
      throw FormatException('Dezena inválida em $fieldName: $item.');
    }
    result.add(parsed);
  }
  return result;
}

/// Converte uma lista opcional de 6 dezenas (ex.: ordem de sorteio).
///
/// Retorna `null` se o valor for ausente, vazio ou não contiver 6 dezenas válidas.
List<int>? parseOptionalDrawOrder(Object? value) {
  if (value is! List || value.length != 6) return null;
  final result = <int>[];
  final seen = <int>{};
  for (final item in value) {
    final parsed = parseIntValue(item);
    if (parsed == null || parsed < 1 || parsed > 60 || !seen.add(parsed)) {
      return null;
    }
    result.add(parsed);
  }
  return result;
}
