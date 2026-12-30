import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/draw_result.dart';
import '../../domain/models/lottery_game_type.dart';

/// Headers padrão enviados nas requisições às APIs públicas de loterias.
const Map<String, String> defaultLotteryHeaders = {
  'User-Agent': 'Mozilla/5.0',
  'Accept': 'application/json',
};

/// Contrato comum para provedores de resultados de loterias.
abstract class LotteryApiProvider {
  /// Nome legível do provedor (usado em logs e erros de fallback).
  String get name;

  /// Busca o último concurso disponível no provedor para [gameType].
  Future<DrawResult> fetchLatest({
    LotteryGameType gameType = LotteryGameType.megaSena,
  });

  /// Busca um concurso específico pelo número para [gameType].
  Future<DrawResult> fetchByContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  });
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

/// Converte uma lista JSON opcional de dezenas para `List<int>?`.
///
/// Retorna `null` se [value] for `null` ou lista vazia.
List<int>? parseOptionalNumberList(Object? value, String fieldName) {
  if (value == null) return null;
  if (value is! List) {
    throw FormatException('Lista de dezenas inválida em $fieldName.');
  }
  if (value.isEmpty) return null;
  return parseNumberList(value, fieldName);
}

/// Converte uma lista opcional de dezenas na ordem de sorteio para [gameType].
///
/// Retorna `null` se o valor for ausente, vazio ou não contiver exatamente
/// `spec.drawnCount` dezenas válidas e únicas no intervalo `spec.minBall..spec.maxBall`.
List<int>? parseOptionalDrawOrder(
  Object? value, {
  LotteryGameType gameType = LotteryGameType.megaSena,
}) {
  final spec = gameType.spec;
  if (value is! List || value.length != spec.drawnCount) return null;
  final result = <int>[];
  final seen = <int>{};
  for (final item in value) {
    final parsed = parseIntValue(item);
    if (parsed == null || !spec.isValidBall(parsed) || !seen.add(parsed)) {
      return null;
    }
    result.add(parsed);
  }
  return result;
}

/// Resultado intermediário do parse dinâmico de faixas de premiação.
class ParsedPrizeTiers {
  const ParsedPrizeTiers({
    this.prizeTiers,
    this.secondaryPrizeTiers,
    this.senaPrize,
    this.quinaPrize,
    this.quadraPrize,
    this.senaWinners,
    this.quinaWinners,
    this.quadraWinners,
  });

  final List<PrizeTierResult>? prizeTiers;
  final List<PrizeTierResult>? secondaryPrizeTiers;
  final double? senaPrize;
  final double? quinaPrize;
  final double? quadraPrize;
  final int? senaWinners;
  final int? quinaWinners;
  final int? quadraWinners;
}

/// Mapeia dinamicamente a lista de rateio JSON para [PrizeTierResult] conforme [gameType].
///
/// Em modalidades com segundo sorteio (`spec.hasSecondaryDraw == true`, como Dupla Sena),
/// faixas além de `spec.prizeTiers.length` (ex.: `5..8`) são reindexadas (`1..4`) em
/// `secondaryPrizeTiers`. Para [LotteryGameType.megaSena], mantém os campos legados
/// `sena/quina/quadra` preenchidos.
ParsedPrizeTiers parsePrizeTiers(
  Object? rawList, {
  required LotteryGameType gameType,
  required String winnersKey,
  String prizeKey = 'valorPremio',
  String tierKey = 'faixa',
}) {
  if (rawList is! List || rawList.isEmpty) {
    return const ParsedPrizeTiers();
  }

  final spec = gameType.spec;
  final specByTier = {
    for (final tierSpec in spec.prizeTiers) tierSpec.tier: tierSpec,
  };
  final tierCount = spec.prizeTiers.length;

  final primary = <PrizeTierResult>[];
  final secondary = <PrizeTierResult>[];

  double? senaPrize;
  double? quinaPrize;
  double? quadraPrize;
  int? senaWinners;
  int? quinaWinners;
  int? quadraWinners;

  for (final item in rawList) {
    if (item is! Map) continue;
    final faixa = parseIntValue(item[tierKey]);
    if (faixa == null) continue;

    final prize = parseDoubleValue(item[prizeKey]);
    final winners = parseIntValue(item[winnersKey]);

    if (spec.hasSecondaryDraw && faixa > tierCount && faixa <= tierCount * 2) {
      final reindexedTier = faixa - tierCount;
      final tierSpec = specByTier[reindexedTier];
      if (tierSpec != null) {
        secondary.add(
          PrizeTierResult(
            tier: tierSpec.tier,
            hitCount: tierSpec.hitCount,
            label: tierSpec.label,
            winners: winners,
            prize: prize,
          ),
        );
      }
      continue;
    }

    final tierSpec = specByTier[faixa];
    if (tierSpec != null) {
      primary.add(
        PrizeTierResult(
          tier: tierSpec.tier,
          hitCount: tierSpec.hitCount,
          label: tierSpec.label,
          winners: winners,
          prize: prize,
        ),
      );
    }

    if (gameType == LotteryGameType.megaSena) {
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

  primary.sort((a, b) => a.tier.compareTo(b.tier));
  secondary.sort((a, b) => a.tier.compareTo(b.tier));

  return ParsedPrizeTiers(
    prizeTiers: primary.isEmpty ? null : List.unmodifiable(primary),
    secondaryPrizeTiers: secondary.isEmpty
        ? null
        : List.unmodifiable(secondary),
    senaPrize: senaPrize,
    quinaPrize: quinaPrize,
    quadraPrize: quadraPrize,
    senaWinners: senaWinners,
    quinaWinners: quinaWinners,
    quadraWinners: quadraWinners,
  );
}
