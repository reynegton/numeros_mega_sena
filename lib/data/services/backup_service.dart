import 'dart:convert';

import '../../domain/models/draw_result.dart';
import '../../domain/models/favorite_game.dart';
import '../../domain/models/lottery_game_type.dart';
import '../../domain/models/ticket.dart';

/// Snapshot completo e versionado dos dados do usuário para backup/restauração.
class AppBackupSnapshot {
  AppBackupSnapshot({
    required this.schemaVersion,
    required this.exportedAt,
    required List<Ticket> tickets,
    required List<FavoriteGame> favorites,
    required List<DrawResult> manualDraws,
    required Map<String, String> settings,
  }) : tickets = List.unmodifiable(tickets),
       favorites = List.unmodifiable(favorites),
       manualDraws = List.unmodifiable(manualDraws),
       settings = Map.unmodifiable(settings);

  static const int currentSchemaVersion = 2;

  final int schemaVersion;
  final DateTime exportedAt;
  final List<Ticket> tickets;
  final List<FavoriteGame> favorites;
  final List<DrawResult> manualDraws;
  final Map<String, String> settings;
}

/// Erro lançado quando o conteúdo de um backup JSON é inválido ou incompatível.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Serviço de exportação/importação de backup JSON versionado e exportação CSV.
class BackupService {
  const BackupService();

  static const JsonEncoder _prettyJsonEncoder = JsonEncoder.withIndent('  ');

  static const String _csvHeader =
      'id,titulo,concurso_inicial,qtd_concursos,bolao,total_cotas,minhas_cotas,valor_pago,criado_em,jogo_rotulo,dezenas,observacoes';

  /// Serializa os dados do usuário em JSON formatado com `schemaVersion: 2`.
  ///
  /// Resultados com `isSimulation == true` ou `source != DrawSource.manual`
  /// são ignorados ao serializar `manualDraws`.
  String exportToJson({
    required List<Ticket> tickets,
    required List<FavoriteGame> favorites,
    required List<DrawResult> manualDraws,
    required Map<String, String> settings,
    DateTime? exportedAt,
  }) {
    final timestamp = (exportedAt ?? DateTime.now()).toUtc();
    final filteredDraws = manualDraws
        .where(
          (draw) => !draw.isSimulation && draw.source == DrawSource.manual,
        )
        .toList();

    final payload = <String, Object?>{
      'schemaVersion': AppBackupSnapshot.currentSchemaVersion,
      'exportedAt': timestamp.toIso8601String(),
      'tickets': tickets.map(_ticketToJson).toList(),
      'favorites': favorites.map(_favoriteToJson).toList(),
      'manualDraws': filteredDraws.map(_drawToJson).toList(),
      'settings': settings,
    };

    return _prettyJsonEncoder.convert(payload);
  }

  /// Importa e valida um backup JSON versionado, normalizando pelos modelos de domínio.
  ///
  /// Lança [BackupFormatException] em caso de JSON inválido, versão incompatível
  /// ou campos ausentes/malformados.
  AppBackupSnapshot importFromJson(String jsonContent) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonContent);
    } on FormatException catch (e) {
      throw BackupFormatException('JSON malformado: ${e.message}');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'O backup deve ser um objeto JSON válido.',
      );
    }

    final schemaVersion = _requireInt(decoded, 'schemaVersion');
    if (schemaVersion != 1 &&
        schemaVersion != AppBackupSnapshot.currentSchemaVersion) {
      throw BackupFormatException(
        'Versão de schema incompatível: $schemaVersion '
        '(esperado: 1 ou ${AppBackupSnapshot.currentSchemaVersion}).',
      );
    }

    final exportedAt = _requireDateTime(decoded, 'exportedAt');
    final tickets = _requireList(decoded, 'tickets')
        .map(_ticketFromJson)
        .toList();
    final favorites = _requireList(decoded, 'favorites')
        .map(_favoriteFromJson)
        .toList();
    final manualDraws = _requireList(decoded, 'manualDraws')
        .map(_drawFromJson)
        .toList();
    final settings = _requireSettings(decoded, 'settings');

    return AppBackupSnapshot(
      schemaVersion: schemaVersion,
      exportedAt: exportedAt,
      tickets: tickets,
      favorites: favorites,
      manualDraws: manualDraws,
      settings: settings,
    );
  }

  /// Exporta os jogos de uma lista de bilhetes para CSV compatível com RFC 4180.
  String exportTicketsToCsv(List<Ticket> tickets) {
    final buffer = StringBuffer()..writeln(_csvHeader);

    for (final ticket in tickets) {
      for (final game in ticket.games) {
        final formattedNumbers = game.numbers
            .map((number) => number.toString().padLeft(2, '0'))
            .join(' ');

        final fields = <String>[
          ticket.id,
          ticket.title ?? '',
          ticket.startContest.toString(),
          ticket.contestCount.toString(),
          ticket.isBolao ? 'true' : 'false',
          ticket.totalShares.toString(),
          ticket.myShares.toString(),
          ticket.amountPaid.toStringAsFixed(2),
          ticket.createdAt.toIso8601String(),
          game.label ?? '',
          formattedNumbers,
          ticket.notes ?? '',
        ];

        buffer.writeln(fields.map(_escapeCsvField).join(','));
      }
    }

    return buffer.toString();
  }

  Map<String, Object?> _ticketToJson(Ticket ticket) {
    return <String, Object?>{
      'id': ticket.id,
      'gameType': ticket.gameType.apiSlug,
      'title': ticket.title,
      'startContest': ticket.startContest,
      'contestCount': ticket.contestCount,
      'games': ticket.games.map(_ticketGameToJson).toList(),
      'isBolao': ticket.isBolao,
      'totalShares': ticket.totalShares,
      'myShares': ticket.myShares,
      'amountPaid': ticket.amountPaid,
      'createdAt': ticket.createdAt.toIso8601String(),
      'notes': ticket.notes,
    };
  }

  Map<String, Object?> _ticketGameToJson(TicketGame game) {
    return <String, Object?>{
      'id': game.id,
      'numbers': game.numbers,
      'label': game.label,
    };
  }

  Map<String, Object?> _favoriteToJson(FavoriteGame favorite) {
    return <String, Object?>{
      'id': favorite.id,
      'gameType': favorite.gameType.apiSlug,
      'name': favorite.name,
      'numbers': favorite.numbers,
      'createdAt': favorite.createdAt.toIso8601String(),
      'notes': favorite.notes,
    };
  }

  Map<String, Object?> _drawToJson(DrawResult draw) {
    return <String, Object?>{
      'gameType': draw.gameType.apiSlug,
      'contestNumber': draw.contestNumber,
      'numbers': draw.numbers,
      'secondaryNumbers': draw.secondaryNumbers,
      'source': draw.source.name,
      'isSimulation': false,
      'drawDate': draw.drawDate?.toIso8601String(),
      'drawOrder': draw.drawOrder,
      'accumulated': draw.accumulated,
      'senaPrize': draw.senaPrize,
      'quinaPrize': draw.quinaPrize,
      'quadraPrize': draw.quadraPrize,
      'senaWinners': draw.senaWinners,
      'quinaWinners': draw.quinaWinners,
      'quadraWinners': draw.quadraWinners,
      'prizeTiers': draw.prizeTiers?.map(_prizeTierToJson).toList(),
      'secondaryPrizeTiers': draw.secondaryPrizeTiers
          ?.map(_prizeTierToJson)
          .toList(),
      'nextContestNumber': draw.nextContestNumber,
      'nextDrawDate': draw.nextDrawDate?.toIso8601String(),
      'estimatedNextPrize': draw.estimatedNextPrize,
      'accumulatedNextPrize': draw.accumulatedNextPrize,
    };
  }

  Map<String, Object?> _prizeTierToJson(PrizeTierResult tier) {
    return <String, Object?>{
      'tier': tier.tier,
      'hitCount': tier.hitCount,
      'label': tier.label,
      'winners': tier.winners,
      'prize': tier.prize,
    };
  }

  Ticket _ticketFromJson(Object? raw) {
    final map = _requireMap(raw, 'bilhete');
    try {
      final gameType = _parseGameType(map);
      final games = _requireList(map, 'games')
          .map((item) => _ticketGameFromJson(item, gameType: gameType))
          .toList();
      return Ticket(
        id: _requireString(map, 'id'),
        gameType: gameType,
        title: _optionalString(map, 'title'),
        startContest: _requireInt(map, 'startContest'),
        contestCount: _optionalInt(map, 'contestCount') ?? 1,
        games: games,
        isBolao: _optionalBool(map, 'isBolao') ?? false,
        totalShares: _optionalInt(map, 'totalShares') ?? 1,
        myShares: _optionalInt(map, 'myShares') ?? 1,
        amountPaid: _requireDouble(map, 'amountPaid'),
        createdAt: _requireDateTime(map, 'createdAt'),
        notes: _optionalString(map, 'notes'),
      );
    } on ArgumentError catch (e) {
      throw BackupFormatException('Bilhete inválido: ${e.message}');
    }
  }

  TicketGame _ticketGameFromJson(
    Object? raw, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final map = _requireMap(raw, 'jogo do bilhete');
    try {
      final effectiveGameType = map.containsKey('gameType')
          ? _parseGameType(map)
          : gameType;
      return TicketGame(
        id: _requireString(map, 'id'),
        numbers: _requireIntList(map, 'numbers'),
        label: _optionalString(map, 'label'),
        gameType: effectiveGameType,
      );
    } on ArgumentError catch (e) {
      throw BackupFormatException('Jogo inválido: ${e.message}');
    }
  }

  FavoriteGame _favoriteFromJson(Object? raw) {
    final map = _requireMap(raw, 'favorito');
    try {
      return FavoriteGame(
        id: _requireString(map, 'id'),
        name: _requireString(map, 'name'),
        numbers: _requireIntList(map, 'numbers'),
        createdAt: _requireDateTime(map, 'createdAt'),
        notes: _optionalString(map, 'notes'),
        gameType: _parseGameType(map),
      );
    } on ArgumentError catch (e) {
      throw BackupFormatException('Favorito inválido: ${e.message}');
    }
  }

  DrawResult _drawFromJson(Object? raw) {
    final map = _requireMap(raw, 'sorteio manual');
    final isSimulation = _optionalBool(map, 'isSimulation') ?? false;
    if (isSimulation) {
      throw const BackupFormatException(
        'O backup não pode conter sorteios de simulação.',
      );
    }

    final sourceName = _optionalString(map, 'source') ?? DrawSource.manual.name;
    if (sourceName != DrawSource.manual.name) {
      throw BackupFormatException(
        'Origem inválida para sorteio manual: "$sourceName".',
      );
    }

    try {
      return DrawResult(
        contestNumber: _requireInt(map, 'contestNumber'),
        numbers: _requireIntList(map, 'numbers'),
        source: DrawSource.manual,
        gameType: _parseGameType(map),
        secondaryNumbers: _optionalIntList(map, 'secondaryNumbers'),
        isSimulation: false,
        drawDate: _optionalDateTime(map, 'drawDate'),
        drawOrder: _optionalIntList(map, 'drawOrder'),
        accumulated: _optionalBool(map, 'accumulated'),
        senaPrize: _optionalDouble(map, 'senaPrize'),
        quinaPrize: _optionalDouble(map, 'quinaPrize'),
        quadraPrize: _optionalDouble(map, 'quadraPrize'),
        senaWinners: _optionalInt(map, 'senaWinners'),
        quinaWinners: _optionalInt(map, 'quinaWinners'),
        quadraWinners: _optionalInt(map, 'quadraWinners'),
        prizeTiers: _optionalPrizeTierList(map, 'prizeTiers'),
        secondaryPrizeTiers: _optionalPrizeTierList(
          map,
          'secondaryPrizeTiers',
        ),
        nextContestNumber: _optionalInt(map, 'nextContestNumber'),
        nextDrawDate: _optionalDateTime(map, 'nextDrawDate'),
        estimatedNextPrize: _optionalDouble(map, 'estimatedNextPrize'),
        accumulatedNextPrize: _optionalDouble(map, 'accumulatedNextPrize'),
      );
    } on ArgumentError catch (e) {
      throw BackupFormatException('Sorteio manual inválido: ${e.message}');
    }
  }

  LotteryGameType _parseGameType(Map<String, dynamic> map) {
    final raw = _optionalString(map, 'gameType');
    if (raw == null) {
      return LotteryGameType.megaSena;
    }
    final parsed = LotteryGameType.tryFromSlug(raw);
    if (parsed == null) {
      throw BackupFormatException(
        'Modalidade de loteria desconhecida: "$raw".',
      );
    }
    return parsed;
  }

  List<PrizeTierResult>? _optionalPrizeTierList(
    Map<String, dynamic> map,
    String key,
  ) {
    final value = map[key];
    if (value == null) return null;
    if (value is! List<Object?>) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperada uma lista de faixas ou null.',
      );
    }
    return value.map((item) {
      final tierMap = _requireMap(item, 'faixa de premiação');
      final rawLabel = tierMap['label'];
      if (rawLabel is! String) {
        throw const BackupFormatException(
          'Campo "label" inválido em faixa de premiação: esperada uma string.',
        );
      }
      return PrizeTierResult(
        tier: _requireInt(tierMap, 'tier'),
        hitCount: _requireInt(tierMap, 'hitCount'),
        label: rawLabel,
        winners: _optionalInt(tierMap, 'winners'),
        prize: _optionalDouble(tierMap, 'prize'),
      );
    }).toList();
  }

  Map<String, String> _requireSettings(
    Map<String, dynamic> parent,
    String key,
  ) {
    final raw = parent[key];
    if (raw is! Map<String, dynamic>) {
      throw BackupFormatException(
        'Campo "$key" ausente ou inválido: esperado um objeto.',
      );
    }

    final result = <String, String>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is! String) {
        throw BackupFormatException(
          'Configuração "${entry.key}" deve ser uma string.',
        );
      }
      result[entry.key] = value;
    }
    return result;
  }

  Map<String, dynamic> _requireMap(Object? raw, String context) {
    if (raw is! Map<String, dynamic>) {
      throw BackupFormatException(
        'Item de $context inválido: esperado um objeto JSON.',
      );
    }
    return raw;
  }

  List<Object?> _requireList(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! List<Object?>) {
      throw BackupFormatException(
        'Campo "$key" ausente ou inválido: esperada uma lista.',
      );
    }
    return value;
  }

  String _requireString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.isEmpty) {
      throw BackupFormatException(
        'Campo "$key" ausente ou inválido: esperada uma string não vazia.',
      );
    }
    return value;
  }

  String? _optionalString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! String) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperada uma string ou null.',
      );
    }
    return value;
  }

  int _requireInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! int) {
      throw BackupFormatException(
        'Campo "$key" ausente ou inválido: esperado um número inteiro.',
      );
    }
    return value;
  }

  int? _optionalInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! int) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperado um número inteiro ou null.',
      );
    }
    return value;
  }

  double _requireDouble(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! num) {
      throw BackupFormatException(
        'Campo "$key" ausente ou inválido: esperado um número.',
      );
    }
    return value.toDouble();
  }

  double? _optionalDouble(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! num) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperado um número ou null.',
      );
    }
    return value.toDouble();
  }

  bool? _optionalBool(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! bool) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperado um booleano ou null.',
      );
    }
    return value;
  }

  DateTime _requireDateTime(Map<String, dynamic> map, String key) {
    final value = _requireString(map, key);
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw BackupFormatException(
        'Campo "$key" inválido: data ISO 8601 esperada.',
      );
    }
    return parsed;
  }

  DateTime? _optionalDateTime(Map<String, dynamic> map, String key) {
    final value = _optionalString(map, key);
    if (value == null) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw BackupFormatException(
        'Campo "$key" inválido: data ISO 8601 esperada.',
      );
    }
    return parsed;
  }

  List<int> _requireIntList(Map<String, dynamic> map, String key) {
    final rawList = _requireList(map, key);
    return _convertIntList(rawList, key);
  }

  List<int>? _optionalIntList(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! List<Object?>) {
      throw BackupFormatException(
        'Campo "$key" inválido: esperada uma lista de inteiros ou null.',
      );
    }
    return _convertIntList(value, key);
  }

  List<int> _convertIntList(List<Object?> rawList, String key) {
    final result = <int>[];
    for (final item in rawList) {
      if (item is! int) {
        throw BackupFormatException(
          'Campo "$key" inválido: todos os itens devem ser inteiros.',
        );
      }
      result.add(item);
    }
    return result;
  }

  String _escapeCsvField(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      final escaped = value.replaceAll('"', '""');
      return '"$escaped"';
    }
    return value;
  }
}
