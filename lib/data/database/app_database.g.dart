// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DrawsTableTable extends DrawsTable
    with TableInfo<$DrawsTableTable, DrawsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DrawsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _gameTypeMeta = const VerificationMeta(
    'gameType',
  );
  @override
  late final GeneratedColumn<String> gameType = GeneratedColumn<String>(
    'game_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('megasena'),
  );
  static const VerificationMeta _contestNumberMeta = const VerificationMeta(
    'contestNumber',
  );
  @override
  late final GeneratedColumn<int> contestNumber = GeneratedColumn<int>(
    'contest_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numbersJsonMeta = const VerificationMeta(
    'numbersJson',
  );
  @override
  late final GeneratedColumn<String> numbersJson = GeneratedColumn<String>(
    'numbers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _secondaryNumbersJsonMeta =
      const VerificationMeta('secondaryNumbersJson');
  @override
  late final GeneratedColumn<String> secondaryNumbersJson =
      GeneratedColumn<String>(
        'secondary_numbers_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _drawOrderJsonMeta = const VerificationMeta(
    'drawOrderJson',
  );
  @override
  late final GeneratedColumn<String> drawOrderJson = GeneratedColumn<String>(
    'draw_order_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _drawDateIsoMeta = const VerificationMeta(
    'drawDateIso',
  );
  @override
  late final GeneratedColumn<String> drawDateIso = GeneratedColumn<String>(
    'draw_date_iso',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accumulatedMeta = const VerificationMeta(
    'accumulated',
  );
  @override
  late final GeneratedColumn<bool> accumulated = GeneratedColumn<bool>(
    'accumulated',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("accumulated" IN (0, 1))',
    ),
  );
  static const VerificationMeta _senaPrizeMeta = const VerificationMeta(
    'senaPrize',
  );
  @override
  late final GeneratedColumn<double> senaPrize = GeneratedColumn<double>(
    'sena_prize',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quinaPrizeMeta = const VerificationMeta(
    'quinaPrize',
  );
  @override
  late final GeneratedColumn<double> quinaPrize = GeneratedColumn<double>(
    'quina_prize',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quadraPrizeMeta = const VerificationMeta(
    'quadraPrize',
  );
  @override
  late final GeneratedColumn<double> quadraPrize = GeneratedColumn<double>(
    'quadra_prize',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _senaWinnersMeta = const VerificationMeta(
    'senaWinners',
  );
  @override
  late final GeneratedColumn<int> senaWinners = GeneratedColumn<int>(
    'sena_winners',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quinaWinnersMeta = const VerificationMeta(
    'quinaWinners',
  );
  @override
  late final GeneratedColumn<int> quinaWinners = GeneratedColumn<int>(
    'quina_winners',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quadraWinnersMeta = const VerificationMeta(
    'quadraWinners',
  );
  @override
  late final GeneratedColumn<int> quadraWinners = GeneratedColumn<int>(
    'quadra_winners',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _prizeTiersJsonMeta = const VerificationMeta(
    'prizeTiersJson',
  );
  @override
  late final GeneratedColumn<String> prizeTiersJson = GeneratedColumn<String>(
    'prize_tiers_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secondaryPrizeTiersJsonMeta =
      const VerificationMeta('secondaryPrizeTiersJson');
  @override
  late final GeneratedColumn<String> secondaryPrizeTiersJson =
      GeneratedColumn<String>(
        'secondary_prize_tiers_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _nextContestNumberMeta = const VerificationMeta(
    'nextContestNumber',
  );
  @override
  late final GeneratedColumn<int> nextContestNumber = GeneratedColumn<int>(
    'next_contest_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextDrawDateIsoMeta = const VerificationMeta(
    'nextDrawDateIso',
  );
  @override
  late final GeneratedColumn<String> nextDrawDateIso = GeneratedColumn<String>(
    'next_draw_date_iso',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _estimatedNextPrizeMeta =
      const VerificationMeta('estimatedNextPrize');
  @override
  late final GeneratedColumn<double> estimatedNextPrize =
      GeneratedColumn<double>(
        'estimated_next_prize',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _accumulatedNextPrizeMeta =
      const VerificationMeta('accumulatedNextPrize');
  @override
  late final GeneratedColumn<double> accumulatedNextPrize =
      GeneratedColumn<double>(
        'accumulated_next_prize',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _updatedAtIsoMeta = const VerificationMeta(
    'updatedAtIso',
  );
  @override
  late final GeneratedColumn<String> updatedAtIso = GeneratedColumn<String>(
    'updated_at_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    gameType,
    contestNumber,
    numbersJson,
    secondaryNumbersJson,
    drawOrderJson,
    drawDateIso,
    source,
    accumulated,
    senaPrize,
    quinaPrize,
    quadraPrize,
    senaWinners,
    quinaWinners,
    quadraWinners,
    prizeTiersJson,
    secondaryPrizeTiersJson,
    nextContestNumber,
    nextDrawDateIso,
    estimatedNextPrize,
    accumulatedNextPrize,
    updatedAtIso,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'draws';
  @override
  VerificationContext validateIntegrity(
    Insertable<DrawsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('game_type')) {
      context.handle(
        _gameTypeMeta,
        gameType.isAcceptableOrUnknown(data['game_type']!, _gameTypeMeta),
      );
    }
    if (data.containsKey('contest_number')) {
      context.handle(
        _contestNumberMeta,
        contestNumber.isAcceptableOrUnknown(
          data['contest_number']!,
          _contestNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contestNumberMeta);
    }
    if (data.containsKey('numbers_json')) {
      context.handle(
        _numbersJsonMeta,
        numbersJson.isAcceptableOrUnknown(
          data['numbers_json']!,
          _numbersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_numbersJsonMeta);
    }
    if (data.containsKey('secondary_numbers_json')) {
      context.handle(
        _secondaryNumbersJsonMeta,
        secondaryNumbersJson.isAcceptableOrUnknown(
          data['secondary_numbers_json']!,
          _secondaryNumbersJsonMeta,
        ),
      );
    }
    if (data.containsKey('draw_order_json')) {
      context.handle(
        _drawOrderJsonMeta,
        drawOrderJson.isAcceptableOrUnknown(
          data['draw_order_json']!,
          _drawOrderJsonMeta,
        ),
      );
    }
    if (data.containsKey('draw_date_iso')) {
      context.handle(
        _drawDateIsoMeta,
        drawDateIso.isAcceptableOrUnknown(
          data['draw_date_iso']!,
          _drawDateIsoMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('accumulated')) {
      context.handle(
        _accumulatedMeta,
        accumulated.isAcceptableOrUnknown(
          data['accumulated']!,
          _accumulatedMeta,
        ),
      );
    }
    if (data.containsKey('sena_prize')) {
      context.handle(
        _senaPrizeMeta,
        senaPrize.isAcceptableOrUnknown(data['sena_prize']!, _senaPrizeMeta),
      );
    }
    if (data.containsKey('quina_prize')) {
      context.handle(
        _quinaPrizeMeta,
        quinaPrize.isAcceptableOrUnknown(data['quina_prize']!, _quinaPrizeMeta),
      );
    }
    if (data.containsKey('quadra_prize')) {
      context.handle(
        _quadraPrizeMeta,
        quadraPrize.isAcceptableOrUnknown(
          data['quadra_prize']!,
          _quadraPrizeMeta,
        ),
      );
    }
    if (data.containsKey('sena_winners')) {
      context.handle(
        _senaWinnersMeta,
        senaWinners.isAcceptableOrUnknown(
          data['sena_winners']!,
          _senaWinnersMeta,
        ),
      );
    }
    if (data.containsKey('quina_winners')) {
      context.handle(
        _quinaWinnersMeta,
        quinaWinners.isAcceptableOrUnknown(
          data['quina_winners']!,
          _quinaWinnersMeta,
        ),
      );
    }
    if (data.containsKey('quadra_winners')) {
      context.handle(
        _quadraWinnersMeta,
        quadraWinners.isAcceptableOrUnknown(
          data['quadra_winners']!,
          _quadraWinnersMeta,
        ),
      );
    }
    if (data.containsKey('prize_tiers_json')) {
      context.handle(
        _prizeTiersJsonMeta,
        prizeTiersJson.isAcceptableOrUnknown(
          data['prize_tiers_json']!,
          _prizeTiersJsonMeta,
        ),
      );
    }
    if (data.containsKey('secondary_prize_tiers_json')) {
      context.handle(
        _secondaryPrizeTiersJsonMeta,
        secondaryPrizeTiersJson.isAcceptableOrUnknown(
          data['secondary_prize_tiers_json']!,
          _secondaryPrizeTiersJsonMeta,
        ),
      );
    }
    if (data.containsKey('next_contest_number')) {
      context.handle(
        _nextContestNumberMeta,
        nextContestNumber.isAcceptableOrUnknown(
          data['next_contest_number']!,
          _nextContestNumberMeta,
        ),
      );
    }
    if (data.containsKey('next_draw_date_iso')) {
      context.handle(
        _nextDrawDateIsoMeta,
        nextDrawDateIso.isAcceptableOrUnknown(
          data['next_draw_date_iso']!,
          _nextDrawDateIsoMeta,
        ),
      );
    }
    if (data.containsKey('estimated_next_prize')) {
      context.handle(
        _estimatedNextPrizeMeta,
        estimatedNextPrize.isAcceptableOrUnknown(
          data['estimated_next_prize']!,
          _estimatedNextPrizeMeta,
        ),
      );
    }
    if (data.containsKey('accumulated_next_prize')) {
      context.handle(
        _accumulatedNextPrizeMeta,
        accumulatedNextPrize.isAcceptableOrUnknown(
          data['accumulated_next_prize']!,
          _accumulatedNextPrizeMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_iso')) {
      context.handle(
        _updatedAtIsoMeta,
        updatedAtIso.isAcceptableOrUnknown(
          data['updated_at_iso']!,
          _updatedAtIsoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtIsoMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {gameType, contestNumber};
  @override
  DrawsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DrawsTableData(
      gameType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_type'],
      )!,
      contestNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contest_number'],
      )!,
      numbersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numbers_json'],
      )!,
      secondaryNumbersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}secondary_numbers_json'],
      ),
      drawOrderJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draw_order_json'],
      ),
      drawDateIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}draw_date_iso'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      accumulated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}accumulated'],
      ),
      senaPrize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sena_prize'],
      ),
      quinaPrize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quina_prize'],
      ),
      quadraPrize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quadra_prize'],
      ),
      senaWinners: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sena_winners'],
      ),
      quinaWinners: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quina_winners'],
      ),
      quadraWinners: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quadra_winners'],
      ),
      prizeTiersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prize_tiers_json'],
      ),
      secondaryPrizeTiersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}secondary_prize_tiers_json'],
      ),
      nextContestNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_contest_number'],
      ),
      nextDrawDateIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_draw_date_iso'],
      ),
      estimatedNextPrize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}estimated_next_prize'],
      ),
      accumulatedNextPrize: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accumulated_next_prize'],
      ),
      updatedAtIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at_iso'],
      )!,
    );
  }

  @override
  $DrawsTableTable createAlias(String alias) {
    return $DrawsTableTable(attachedDatabase, alias);
  }
}

class DrawsTableData extends DataClass implements Insertable<DrawsTableData> {
  final String gameType;
  final int contestNumber;
  final String numbersJson;
  final String? secondaryNumbersJson;
  final String? drawOrderJson;
  final String? drawDateIso;
  final String source;
  final bool? accumulated;
  final double? senaPrize;
  final double? quinaPrize;
  final double? quadraPrize;
  final int? senaWinners;
  final int? quinaWinners;
  final int? quadraWinners;
  final String? prizeTiersJson;
  final String? secondaryPrizeTiersJson;
  final int? nextContestNumber;
  final String? nextDrawDateIso;
  final double? estimatedNextPrize;
  final double? accumulatedNextPrize;
  final String updatedAtIso;
  const DrawsTableData({
    required this.gameType,
    required this.contestNumber,
    required this.numbersJson,
    this.secondaryNumbersJson,
    this.drawOrderJson,
    this.drawDateIso,
    required this.source,
    this.accumulated,
    this.senaPrize,
    this.quinaPrize,
    this.quadraPrize,
    this.senaWinners,
    this.quinaWinners,
    this.quadraWinners,
    this.prizeTiersJson,
    this.secondaryPrizeTiersJson,
    this.nextContestNumber,
    this.nextDrawDateIso,
    this.estimatedNextPrize,
    this.accumulatedNextPrize,
    required this.updatedAtIso,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['game_type'] = Variable<String>(gameType);
    map['contest_number'] = Variable<int>(contestNumber);
    map['numbers_json'] = Variable<String>(numbersJson);
    if (!nullToAbsent || secondaryNumbersJson != null) {
      map['secondary_numbers_json'] = Variable<String>(secondaryNumbersJson);
    }
    if (!nullToAbsent || drawOrderJson != null) {
      map['draw_order_json'] = Variable<String>(drawOrderJson);
    }
    if (!nullToAbsent || drawDateIso != null) {
      map['draw_date_iso'] = Variable<String>(drawDateIso);
    }
    map['source'] = Variable<String>(source);
    if (!nullToAbsent || accumulated != null) {
      map['accumulated'] = Variable<bool>(accumulated);
    }
    if (!nullToAbsent || senaPrize != null) {
      map['sena_prize'] = Variable<double>(senaPrize);
    }
    if (!nullToAbsent || quinaPrize != null) {
      map['quina_prize'] = Variable<double>(quinaPrize);
    }
    if (!nullToAbsent || quadraPrize != null) {
      map['quadra_prize'] = Variable<double>(quadraPrize);
    }
    if (!nullToAbsent || senaWinners != null) {
      map['sena_winners'] = Variable<int>(senaWinners);
    }
    if (!nullToAbsent || quinaWinners != null) {
      map['quina_winners'] = Variable<int>(quinaWinners);
    }
    if (!nullToAbsent || quadraWinners != null) {
      map['quadra_winners'] = Variable<int>(quadraWinners);
    }
    if (!nullToAbsent || prizeTiersJson != null) {
      map['prize_tiers_json'] = Variable<String>(prizeTiersJson);
    }
    if (!nullToAbsent || secondaryPrizeTiersJson != null) {
      map['secondary_prize_tiers_json'] = Variable<String>(
        secondaryPrizeTiersJson,
      );
    }
    if (!nullToAbsent || nextContestNumber != null) {
      map['next_contest_number'] = Variable<int>(nextContestNumber);
    }
    if (!nullToAbsent || nextDrawDateIso != null) {
      map['next_draw_date_iso'] = Variable<String>(nextDrawDateIso);
    }
    if (!nullToAbsent || estimatedNextPrize != null) {
      map['estimated_next_prize'] = Variable<double>(estimatedNextPrize);
    }
    if (!nullToAbsent || accumulatedNextPrize != null) {
      map['accumulated_next_prize'] = Variable<double>(accumulatedNextPrize);
    }
    map['updated_at_iso'] = Variable<String>(updatedAtIso);
    return map;
  }

  DrawsTableCompanion toCompanion(bool nullToAbsent) {
    return DrawsTableCompanion(
      gameType: Value(gameType),
      contestNumber: Value(contestNumber),
      numbersJson: Value(numbersJson),
      secondaryNumbersJson: secondaryNumbersJson == null && nullToAbsent
          ? const Value.absent()
          : Value(secondaryNumbersJson),
      drawOrderJson: drawOrderJson == null && nullToAbsent
          ? const Value.absent()
          : Value(drawOrderJson),
      drawDateIso: drawDateIso == null && nullToAbsent
          ? const Value.absent()
          : Value(drawDateIso),
      source: Value(source),
      accumulated: accumulated == null && nullToAbsent
          ? const Value.absent()
          : Value(accumulated),
      senaPrize: senaPrize == null && nullToAbsent
          ? const Value.absent()
          : Value(senaPrize),
      quinaPrize: quinaPrize == null && nullToAbsent
          ? const Value.absent()
          : Value(quinaPrize),
      quadraPrize: quadraPrize == null && nullToAbsent
          ? const Value.absent()
          : Value(quadraPrize),
      senaWinners: senaWinners == null && nullToAbsent
          ? const Value.absent()
          : Value(senaWinners),
      quinaWinners: quinaWinners == null && nullToAbsent
          ? const Value.absent()
          : Value(quinaWinners),
      quadraWinners: quadraWinners == null && nullToAbsent
          ? const Value.absent()
          : Value(quadraWinners),
      prizeTiersJson: prizeTiersJson == null && nullToAbsent
          ? const Value.absent()
          : Value(prizeTiersJson),
      secondaryPrizeTiersJson: secondaryPrizeTiersJson == null && nullToAbsent
          ? const Value.absent()
          : Value(secondaryPrizeTiersJson),
      nextContestNumber: nextContestNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(nextContestNumber),
      nextDrawDateIso: nextDrawDateIso == null && nullToAbsent
          ? const Value.absent()
          : Value(nextDrawDateIso),
      estimatedNextPrize: estimatedNextPrize == null && nullToAbsent
          ? const Value.absent()
          : Value(estimatedNextPrize),
      accumulatedNextPrize: accumulatedNextPrize == null && nullToAbsent
          ? const Value.absent()
          : Value(accumulatedNextPrize),
      updatedAtIso: Value(updatedAtIso),
    );
  }

  factory DrawsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DrawsTableData(
      gameType: serializer.fromJson<String>(json['gameType']),
      contestNumber: serializer.fromJson<int>(json['contestNumber']),
      numbersJson: serializer.fromJson<String>(json['numbersJson']),
      secondaryNumbersJson: serializer.fromJson<String?>(
        json['secondaryNumbersJson'],
      ),
      drawOrderJson: serializer.fromJson<String?>(json['drawOrderJson']),
      drawDateIso: serializer.fromJson<String?>(json['drawDateIso']),
      source: serializer.fromJson<String>(json['source']),
      accumulated: serializer.fromJson<bool?>(json['accumulated']),
      senaPrize: serializer.fromJson<double?>(json['senaPrize']),
      quinaPrize: serializer.fromJson<double?>(json['quinaPrize']),
      quadraPrize: serializer.fromJson<double?>(json['quadraPrize']),
      senaWinners: serializer.fromJson<int?>(json['senaWinners']),
      quinaWinners: serializer.fromJson<int?>(json['quinaWinners']),
      quadraWinners: serializer.fromJson<int?>(json['quadraWinners']),
      prizeTiersJson: serializer.fromJson<String?>(json['prizeTiersJson']),
      secondaryPrizeTiersJson: serializer.fromJson<String?>(
        json['secondaryPrizeTiersJson'],
      ),
      nextContestNumber: serializer.fromJson<int?>(json['nextContestNumber']),
      nextDrawDateIso: serializer.fromJson<String?>(json['nextDrawDateIso']),
      estimatedNextPrize: serializer.fromJson<double?>(
        json['estimatedNextPrize'],
      ),
      accumulatedNextPrize: serializer.fromJson<double?>(
        json['accumulatedNextPrize'],
      ),
      updatedAtIso: serializer.fromJson<String>(json['updatedAtIso']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'gameType': serializer.toJson<String>(gameType),
      'contestNumber': serializer.toJson<int>(contestNumber),
      'numbersJson': serializer.toJson<String>(numbersJson),
      'secondaryNumbersJson': serializer.toJson<String?>(secondaryNumbersJson),
      'drawOrderJson': serializer.toJson<String?>(drawOrderJson),
      'drawDateIso': serializer.toJson<String?>(drawDateIso),
      'source': serializer.toJson<String>(source),
      'accumulated': serializer.toJson<bool?>(accumulated),
      'senaPrize': serializer.toJson<double?>(senaPrize),
      'quinaPrize': serializer.toJson<double?>(quinaPrize),
      'quadraPrize': serializer.toJson<double?>(quadraPrize),
      'senaWinners': serializer.toJson<int?>(senaWinners),
      'quinaWinners': serializer.toJson<int?>(quinaWinners),
      'quadraWinners': serializer.toJson<int?>(quadraWinners),
      'prizeTiersJson': serializer.toJson<String?>(prizeTiersJson),
      'secondaryPrizeTiersJson': serializer.toJson<String?>(
        secondaryPrizeTiersJson,
      ),
      'nextContestNumber': serializer.toJson<int?>(nextContestNumber),
      'nextDrawDateIso': serializer.toJson<String?>(nextDrawDateIso),
      'estimatedNextPrize': serializer.toJson<double?>(estimatedNextPrize),
      'accumulatedNextPrize': serializer.toJson<double?>(accumulatedNextPrize),
      'updatedAtIso': serializer.toJson<String>(updatedAtIso),
    };
  }

  DrawsTableData copyWith({
    String? gameType,
    int? contestNumber,
    String? numbersJson,
    Value<String?> secondaryNumbersJson = const Value.absent(),
    Value<String?> drawOrderJson = const Value.absent(),
    Value<String?> drawDateIso = const Value.absent(),
    String? source,
    Value<bool?> accumulated = const Value.absent(),
    Value<double?> senaPrize = const Value.absent(),
    Value<double?> quinaPrize = const Value.absent(),
    Value<double?> quadraPrize = const Value.absent(),
    Value<int?> senaWinners = const Value.absent(),
    Value<int?> quinaWinners = const Value.absent(),
    Value<int?> quadraWinners = const Value.absent(),
    Value<String?> prizeTiersJson = const Value.absent(),
    Value<String?> secondaryPrizeTiersJson = const Value.absent(),
    Value<int?> nextContestNumber = const Value.absent(),
    Value<String?> nextDrawDateIso = const Value.absent(),
    Value<double?> estimatedNextPrize = const Value.absent(),
    Value<double?> accumulatedNextPrize = const Value.absent(),
    String? updatedAtIso,
  }) => DrawsTableData(
    gameType: gameType ?? this.gameType,
    contestNumber: contestNumber ?? this.contestNumber,
    numbersJson: numbersJson ?? this.numbersJson,
    secondaryNumbersJson: secondaryNumbersJson.present
        ? secondaryNumbersJson.value
        : this.secondaryNumbersJson,
    drawOrderJson: drawOrderJson.present
        ? drawOrderJson.value
        : this.drawOrderJson,
    drawDateIso: drawDateIso.present ? drawDateIso.value : this.drawDateIso,
    source: source ?? this.source,
    accumulated: accumulated.present ? accumulated.value : this.accumulated,
    senaPrize: senaPrize.present ? senaPrize.value : this.senaPrize,
    quinaPrize: quinaPrize.present ? quinaPrize.value : this.quinaPrize,
    quadraPrize: quadraPrize.present ? quadraPrize.value : this.quadraPrize,
    senaWinners: senaWinners.present ? senaWinners.value : this.senaWinners,
    quinaWinners: quinaWinners.present ? quinaWinners.value : this.quinaWinners,
    quadraWinners: quadraWinners.present
        ? quadraWinners.value
        : this.quadraWinners,
    prizeTiersJson: prizeTiersJson.present
        ? prizeTiersJson.value
        : this.prizeTiersJson,
    secondaryPrizeTiersJson: secondaryPrizeTiersJson.present
        ? secondaryPrizeTiersJson.value
        : this.secondaryPrizeTiersJson,
    nextContestNumber: nextContestNumber.present
        ? nextContestNumber.value
        : this.nextContestNumber,
    nextDrawDateIso: nextDrawDateIso.present
        ? nextDrawDateIso.value
        : this.nextDrawDateIso,
    estimatedNextPrize: estimatedNextPrize.present
        ? estimatedNextPrize.value
        : this.estimatedNextPrize,
    accumulatedNextPrize: accumulatedNextPrize.present
        ? accumulatedNextPrize.value
        : this.accumulatedNextPrize,
    updatedAtIso: updatedAtIso ?? this.updatedAtIso,
  );
  DrawsTableData copyWithCompanion(DrawsTableCompanion data) {
    return DrawsTableData(
      gameType: data.gameType.present ? data.gameType.value : this.gameType,
      contestNumber: data.contestNumber.present
          ? data.contestNumber.value
          : this.contestNumber,
      numbersJson: data.numbersJson.present
          ? data.numbersJson.value
          : this.numbersJson,
      secondaryNumbersJson: data.secondaryNumbersJson.present
          ? data.secondaryNumbersJson.value
          : this.secondaryNumbersJson,
      drawOrderJson: data.drawOrderJson.present
          ? data.drawOrderJson.value
          : this.drawOrderJson,
      drawDateIso: data.drawDateIso.present
          ? data.drawDateIso.value
          : this.drawDateIso,
      source: data.source.present ? data.source.value : this.source,
      accumulated: data.accumulated.present
          ? data.accumulated.value
          : this.accumulated,
      senaPrize: data.senaPrize.present ? data.senaPrize.value : this.senaPrize,
      quinaPrize: data.quinaPrize.present
          ? data.quinaPrize.value
          : this.quinaPrize,
      quadraPrize: data.quadraPrize.present
          ? data.quadraPrize.value
          : this.quadraPrize,
      senaWinners: data.senaWinners.present
          ? data.senaWinners.value
          : this.senaWinners,
      quinaWinners: data.quinaWinners.present
          ? data.quinaWinners.value
          : this.quinaWinners,
      quadraWinners: data.quadraWinners.present
          ? data.quadraWinners.value
          : this.quadraWinners,
      prizeTiersJson: data.prizeTiersJson.present
          ? data.prizeTiersJson.value
          : this.prizeTiersJson,
      secondaryPrizeTiersJson: data.secondaryPrizeTiersJson.present
          ? data.secondaryPrizeTiersJson.value
          : this.secondaryPrizeTiersJson,
      nextContestNumber: data.nextContestNumber.present
          ? data.nextContestNumber.value
          : this.nextContestNumber,
      nextDrawDateIso: data.nextDrawDateIso.present
          ? data.nextDrawDateIso.value
          : this.nextDrawDateIso,
      estimatedNextPrize: data.estimatedNextPrize.present
          ? data.estimatedNextPrize.value
          : this.estimatedNextPrize,
      accumulatedNextPrize: data.accumulatedNextPrize.present
          ? data.accumulatedNextPrize.value
          : this.accumulatedNextPrize,
      updatedAtIso: data.updatedAtIso.present
          ? data.updatedAtIso.value
          : this.updatedAtIso,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DrawsTableData(')
          ..write('gameType: $gameType, ')
          ..write('contestNumber: $contestNumber, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('secondaryNumbersJson: $secondaryNumbersJson, ')
          ..write('drawOrderJson: $drawOrderJson, ')
          ..write('drawDateIso: $drawDateIso, ')
          ..write('source: $source, ')
          ..write('accumulated: $accumulated, ')
          ..write('senaPrize: $senaPrize, ')
          ..write('quinaPrize: $quinaPrize, ')
          ..write('quadraPrize: $quadraPrize, ')
          ..write('senaWinners: $senaWinners, ')
          ..write('quinaWinners: $quinaWinners, ')
          ..write('quadraWinners: $quadraWinners, ')
          ..write('prizeTiersJson: $prizeTiersJson, ')
          ..write('secondaryPrizeTiersJson: $secondaryPrizeTiersJson, ')
          ..write('nextContestNumber: $nextContestNumber, ')
          ..write('nextDrawDateIso: $nextDrawDateIso, ')
          ..write('estimatedNextPrize: $estimatedNextPrize, ')
          ..write('accumulatedNextPrize: $accumulatedNextPrize, ')
          ..write('updatedAtIso: $updatedAtIso')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    gameType,
    contestNumber,
    numbersJson,
    secondaryNumbersJson,
    drawOrderJson,
    drawDateIso,
    source,
    accumulated,
    senaPrize,
    quinaPrize,
    quadraPrize,
    senaWinners,
    quinaWinners,
    quadraWinners,
    prizeTiersJson,
    secondaryPrizeTiersJson,
    nextContestNumber,
    nextDrawDateIso,
    estimatedNextPrize,
    accumulatedNextPrize,
    updatedAtIso,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DrawsTableData &&
          other.gameType == this.gameType &&
          other.contestNumber == this.contestNumber &&
          other.numbersJson == this.numbersJson &&
          other.secondaryNumbersJson == this.secondaryNumbersJson &&
          other.drawOrderJson == this.drawOrderJson &&
          other.drawDateIso == this.drawDateIso &&
          other.source == this.source &&
          other.accumulated == this.accumulated &&
          other.senaPrize == this.senaPrize &&
          other.quinaPrize == this.quinaPrize &&
          other.quadraPrize == this.quadraPrize &&
          other.senaWinners == this.senaWinners &&
          other.quinaWinners == this.quinaWinners &&
          other.quadraWinners == this.quadraWinners &&
          other.prizeTiersJson == this.prizeTiersJson &&
          other.secondaryPrizeTiersJson == this.secondaryPrizeTiersJson &&
          other.nextContestNumber == this.nextContestNumber &&
          other.nextDrawDateIso == this.nextDrawDateIso &&
          other.estimatedNextPrize == this.estimatedNextPrize &&
          other.accumulatedNextPrize == this.accumulatedNextPrize &&
          other.updatedAtIso == this.updatedAtIso);
}

class DrawsTableCompanion extends UpdateCompanion<DrawsTableData> {
  final Value<String> gameType;
  final Value<int> contestNumber;
  final Value<String> numbersJson;
  final Value<String?> secondaryNumbersJson;
  final Value<String?> drawOrderJson;
  final Value<String?> drawDateIso;
  final Value<String> source;
  final Value<bool?> accumulated;
  final Value<double?> senaPrize;
  final Value<double?> quinaPrize;
  final Value<double?> quadraPrize;
  final Value<int?> senaWinners;
  final Value<int?> quinaWinners;
  final Value<int?> quadraWinners;
  final Value<String?> prizeTiersJson;
  final Value<String?> secondaryPrizeTiersJson;
  final Value<int?> nextContestNumber;
  final Value<String?> nextDrawDateIso;
  final Value<double?> estimatedNextPrize;
  final Value<double?> accumulatedNextPrize;
  final Value<String> updatedAtIso;
  final Value<int> rowid;
  const DrawsTableCompanion({
    this.gameType = const Value.absent(),
    this.contestNumber = const Value.absent(),
    this.numbersJson = const Value.absent(),
    this.secondaryNumbersJson = const Value.absent(),
    this.drawOrderJson = const Value.absent(),
    this.drawDateIso = const Value.absent(),
    this.source = const Value.absent(),
    this.accumulated = const Value.absent(),
    this.senaPrize = const Value.absent(),
    this.quinaPrize = const Value.absent(),
    this.quadraPrize = const Value.absent(),
    this.senaWinners = const Value.absent(),
    this.quinaWinners = const Value.absent(),
    this.quadraWinners = const Value.absent(),
    this.prizeTiersJson = const Value.absent(),
    this.secondaryPrizeTiersJson = const Value.absent(),
    this.nextContestNumber = const Value.absent(),
    this.nextDrawDateIso = const Value.absent(),
    this.estimatedNextPrize = const Value.absent(),
    this.accumulatedNextPrize = const Value.absent(),
    this.updatedAtIso = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DrawsTableCompanion.insert({
    this.gameType = const Value.absent(),
    required int contestNumber,
    required String numbersJson,
    this.secondaryNumbersJson = const Value.absent(),
    this.drawOrderJson = const Value.absent(),
    this.drawDateIso = const Value.absent(),
    required String source,
    this.accumulated = const Value.absent(),
    this.senaPrize = const Value.absent(),
    this.quinaPrize = const Value.absent(),
    this.quadraPrize = const Value.absent(),
    this.senaWinners = const Value.absent(),
    this.quinaWinners = const Value.absent(),
    this.quadraWinners = const Value.absent(),
    this.prizeTiersJson = const Value.absent(),
    this.secondaryPrizeTiersJson = const Value.absent(),
    this.nextContestNumber = const Value.absent(),
    this.nextDrawDateIso = const Value.absent(),
    this.estimatedNextPrize = const Value.absent(),
    this.accumulatedNextPrize = const Value.absent(),
    required String updatedAtIso,
    this.rowid = const Value.absent(),
  }) : contestNumber = Value(contestNumber),
       numbersJson = Value(numbersJson),
       source = Value(source),
       updatedAtIso = Value(updatedAtIso);
  static Insertable<DrawsTableData> custom({
    Expression<String>? gameType,
    Expression<int>? contestNumber,
    Expression<String>? numbersJson,
    Expression<String>? secondaryNumbersJson,
    Expression<String>? drawOrderJson,
    Expression<String>? drawDateIso,
    Expression<String>? source,
    Expression<bool>? accumulated,
    Expression<double>? senaPrize,
    Expression<double>? quinaPrize,
    Expression<double>? quadraPrize,
    Expression<int>? senaWinners,
    Expression<int>? quinaWinners,
    Expression<int>? quadraWinners,
    Expression<String>? prizeTiersJson,
    Expression<String>? secondaryPrizeTiersJson,
    Expression<int>? nextContestNumber,
    Expression<String>? nextDrawDateIso,
    Expression<double>? estimatedNextPrize,
    Expression<double>? accumulatedNextPrize,
    Expression<String>? updatedAtIso,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (gameType != null) 'game_type': gameType,
      if (contestNumber != null) 'contest_number': contestNumber,
      if (numbersJson != null) 'numbers_json': numbersJson,
      if (secondaryNumbersJson != null)
        'secondary_numbers_json': secondaryNumbersJson,
      if (drawOrderJson != null) 'draw_order_json': drawOrderJson,
      if (drawDateIso != null) 'draw_date_iso': drawDateIso,
      if (source != null) 'source': source,
      if (accumulated != null) 'accumulated': accumulated,
      if (senaPrize != null) 'sena_prize': senaPrize,
      if (quinaPrize != null) 'quina_prize': quinaPrize,
      if (quadraPrize != null) 'quadra_prize': quadraPrize,
      if (senaWinners != null) 'sena_winners': senaWinners,
      if (quinaWinners != null) 'quina_winners': quinaWinners,
      if (quadraWinners != null) 'quadra_winners': quadraWinners,
      if (prizeTiersJson != null) 'prize_tiers_json': prizeTiersJson,
      if (secondaryPrizeTiersJson != null)
        'secondary_prize_tiers_json': secondaryPrizeTiersJson,
      if (nextContestNumber != null) 'next_contest_number': nextContestNumber,
      if (nextDrawDateIso != null) 'next_draw_date_iso': nextDrawDateIso,
      if (estimatedNextPrize != null)
        'estimated_next_prize': estimatedNextPrize,
      if (accumulatedNextPrize != null)
        'accumulated_next_prize': accumulatedNextPrize,
      if (updatedAtIso != null) 'updated_at_iso': updatedAtIso,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DrawsTableCompanion copyWith({
    Value<String>? gameType,
    Value<int>? contestNumber,
    Value<String>? numbersJson,
    Value<String?>? secondaryNumbersJson,
    Value<String?>? drawOrderJson,
    Value<String?>? drawDateIso,
    Value<String>? source,
    Value<bool?>? accumulated,
    Value<double?>? senaPrize,
    Value<double?>? quinaPrize,
    Value<double?>? quadraPrize,
    Value<int?>? senaWinners,
    Value<int?>? quinaWinners,
    Value<int?>? quadraWinners,
    Value<String?>? prizeTiersJson,
    Value<String?>? secondaryPrizeTiersJson,
    Value<int?>? nextContestNumber,
    Value<String?>? nextDrawDateIso,
    Value<double?>? estimatedNextPrize,
    Value<double?>? accumulatedNextPrize,
    Value<String>? updatedAtIso,
    Value<int>? rowid,
  }) {
    return DrawsTableCompanion(
      gameType: gameType ?? this.gameType,
      contestNumber: contestNumber ?? this.contestNumber,
      numbersJson: numbersJson ?? this.numbersJson,
      secondaryNumbersJson: secondaryNumbersJson ?? this.secondaryNumbersJson,
      drawOrderJson: drawOrderJson ?? this.drawOrderJson,
      drawDateIso: drawDateIso ?? this.drawDateIso,
      source: source ?? this.source,
      accumulated: accumulated ?? this.accumulated,
      senaPrize: senaPrize ?? this.senaPrize,
      quinaPrize: quinaPrize ?? this.quinaPrize,
      quadraPrize: quadraPrize ?? this.quadraPrize,
      senaWinners: senaWinners ?? this.senaWinners,
      quinaWinners: quinaWinners ?? this.quinaWinners,
      quadraWinners: quadraWinners ?? this.quadraWinners,
      prizeTiersJson: prizeTiersJson ?? this.prizeTiersJson,
      secondaryPrizeTiersJson:
          secondaryPrizeTiersJson ?? this.secondaryPrizeTiersJson,
      nextContestNumber: nextContestNumber ?? this.nextContestNumber,
      nextDrawDateIso: nextDrawDateIso ?? this.nextDrawDateIso,
      estimatedNextPrize: estimatedNextPrize ?? this.estimatedNextPrize,
      accumulatedNextPrize: accumulatedNextPrize ?? this.accumulatedNextPrize,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (gameType.present) {
      map['game_type'] = Variable<String>(gameType.value);
    }
    if (contestNumber.present) {
      map['contest_number'] = Variable<int>(contestNumber.value);
    }
    if (numbersJson.present) {
      map['numbers_json'] = Variable<String>(numbersJson.value);
    }
    if (secondaryNumbersJson.present) {
      map['secondary_numbers_json'] = Variable<String>(
        secondaryNumbersJson.value,
      );
    }
    if (drawOrderJson.present) {
      map['draw_order_json'] = Variable<String>(drawOrderJson.value);
    }
    if (drawDateIso.present) {
      map['draw_date_iso'] = Variable<String>(drawDateIso.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (accumulated.present) {
      map['accumulated'] = Variable<bool>(accumulated.value);
    }
    if (senaPrize.present) {
      map['sena_prize'] = Variable<double>(senaPrize.value);
    }
    if (quinaPrize.present) {
      map['quina_prize'] = Variable<double>(quinaPrize.value);
    }
    if (quadraPrize.present) {
      map['quadra_prize'] = Variable<double>(quadraPrize.value);
    }
    if (senaWinners.present) {
      map['sena_winners'] = Variable<int>(senaWinners.value);
    }
    if (quinaWinners.present) {
      map['quina_winners'] = Variable<int>(quinaWinners.value);
    }
    if (quadraWinners.present) {
      map['quadra_winners'] = Variable<int>(quadraWinners.value);
    }
    if (prizeTiersJson.present) {
      map['prize_tiers_json'] = Variable<String>(prizeTiersJson.value);
    }
    if (secondaryPrizeTiersJson.present) {
      map['secondary_prize_tiers_json'] = Variable<String>(
        secondaryPrizeTiersJson.value,
      );
    }
    if (nextContestNumber.present) {
      map['next_contest_number'] = Variable<int>(nextContestNumber.value);
    }
    if (nextDrawDateIso.present) {
      map['next_draw_date_iso'] = Variable<String>(nextDrawDateIso.value);
    }
    if (estimatedNextPrize.present) {
      map['estimated_next_prize'] = Variable<double>(estimatedNextPrize.value);
    }
    if (accumulatedNextPrize.present) {
      map['accumulated_next_prize'] = Variable<double>(
        accumulatedNextPrize.value,
      );
    }
    if (updatedAtIso.present) {
      map['updated_at_iso'] = Variable<String>(updatedAtIso.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DrawsTableCompanion(')
          ..write('gameType: $gameType, ')
          ..write('contestNumber: $contestNumber, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('secondaryNumbersJson: $secondaryNumbersJson, ')
          ..write('drawOrderJson: $drawOrderJson, ')
          ..write('drawDateIso: $drawDateIso, ')
          ..write('source: $source, ')
          ..write('accumulated: $accumulated, ')
          ..write('senaPrize: $senaPrize, ')
          ..write('quinaPrize: $quinaPrize, ')
          ..write('quadraPrize: $quadraPrize, ')
          ..write('senaWinners: $senaWinners, ')
          ..write('quinaWinners: $quinaWinners, ')
          ..write('quadraWinners: $quadraWinners, ')
          ..write('prizeTiersJson: $prizeTiersJson, ')
          ..write('secondaryPrizeTiersJson: $secondaryPrizeTiersJson, ')
          ..write('nextContestNumber: $nextContestNumber, ')
          ..write('nextDrawDateIso: $nextDrawDateIso, ')
          ..write('estimatedNextPrize: $estimatedNextPrize, ')
          ..write('accumulatedNextPrize: $accumulatedNextPrize, ')
          ..write('updatedAtIso: $updatedAtIso, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TicketsTableTable extends TicketsTable
    with TableInfo<$TicketsTableTable, TicketsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TicketsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gameTypeMeta = const VerificationMeta(
    'gameType',
  );
  @override
  late final GeneratedColumn<String> gameType = GeneratedColumn<String>(
    'game_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('megasena'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startContestMeta = const VerificationMeta(
    'startContest',
  );
  @override
  late final GeneratedColumn<int> startContest = GeneratedColumn<int>(
    'start_contest',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contestCountMeta = const VerificationMeta(
    'contestCount',
  );
  @override
  late final GeneratedColumn<int> contestCount = GeneratedColumn<int>(
    'contest_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBolaoMeta = const VerificationMeta(
    'isBolao',
  );
  @override
  late final GeneratedColumn<bool> isBolao = GeneratedColumn<bool>(
    'is_bolao',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_bolao" IN (0, 1))',
    ),
  );
  static const VerificationMeta _totalSharesMeta = const VerificationMeta(
    'totalShares',
  );
  @override
  late final GeneratedColumn<int> totalShares = GeneratedColumn<int>(
    'total_shares',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mySharesMeta = const VerificationMeta(
    'myShares',
  );
  @override
  late final GeneratedColumn<int> myShares = GeneratedColumn<int>(
    'my_shares',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _amountPaidMeta = const VerificationMeta(
    'amountPaid',
  );
  @override
  late final GeneratedColumn<double> amountPaid = GeneratedColumn<double>(
    'amount_paid',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtIsoMeta = const VerificationMeta(
    'createdAtIso',
  );
  @override
  late final GeneratedColumn<String> createdAtIso = GeneratedColumn<String>(
    'created_at_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gameType,
    title,
    startContest,
    contestCount,
    isBolao,
    totalShares,
    myShares,
    amountPaid,
    createdAtIso,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tickets';
  @override
  VerificationContext validateIntegrity(
    Insertable<TicketsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('game_type')) {
      context.handle(
        _gameTypeMeta,
        gameType.isAcceptableOrUnknown(data['game_type']!, _gameTypeMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('start_contest')) {
      context.handle(
        _startContestMeta,
        startContest.isAcceptableOrUnknown(
          data['start_contest']!,
          _startContestMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startContestMeta);
    }
    if (data.containsKey('contest_count')) {
      context.handle(
        _contestCountMeta,
        contestCount.isAcceptableOrUnknown(
          data['contest_count']!,
          _contestCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contestCountMeta);
    }
    if (data.containsKey('is_bolao')) {
      context.handle(
        _isBolaoMeta,
        isBolao.isAcceptableOrUnknown(data['is_bolao']!, _isBolaoMeta),
      );
    } else if (isInserting) {
      context.missing(_isBolaoMeta);
    }
    if (data.containsKey('total_shares')) {
      context.handle(
        _totalSharesMeta,
        totalShares.isAcceptableOrUnknown(
          data['total_shares']!,
          _totalSharesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalSharesMeta);
    }
    if (data.containsKey('my_shares')) {
      context.handle(
        _mySharesMeta,
        myShares.isAcceptableOrUnknown(data['my_shares']!, _mySharesMeta),
      );
    } else if (isInserting) {
      context.missing(_mySharesMeta);
    }
    if (data.containsKey('amount_paid')) {
      context.handle(
        _amountPaidMeta,
        amountPaid.isAcceptableOrUnknown(data['amount_paid']!, _amountPaidMeta),
      );
    } else if (isInserting) {
      context.missing(_amountPaidMeta);
    }
    if (data.containsKey('created_at_iso')) {
      context.handle(
        _createdAtIsoMeta,
        createdAtIso.isAcceptableOrUnknown(
          data['created_at_iso']!,
          _createdAtIsoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtIsoMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TicketsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TicketsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      gameType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_type'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      startContest: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_contest'],
      )!,
      contestCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}contest_count'],
      )!,
      isBolao: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_bolao'],
      )!,
      totalShares: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_shares'],
      )!,
      myShares: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}my_shares'],
      )!,
      amountPaid: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}amount_paid'],
      )!,
      createdAtIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at_iso'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $TicketsTableTable createAlias(String alias) {
    return $TicketsTableTable(attachedDatabase, alias);
  }
}

class TicketsTableData extends DataClass
    implements Insertable<TicketsTableData> {
  final String id;
  final String gameType;
  final String? title;
  final int startContest;
  final int contestCount;
  final bool isBolao;
  final int totalShares;
  final int myShares;
  final double amountPaid;
  final String createdAtIso;
  final String? notes;
  const TicketsTableData({
    required this.id,
    required this.gameType,
    this.title,
    required this.startContest,
    required this.contestCount,
    required this.isBolao,
    required this.totalShares,
    required this.myShares,
    required this.amountPaid,
    required this.createdAtIso,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['game_type'] = Variable<String>(gameType);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    map['start_contest'] = Variable<int>(startContest);
    map['contest_count'] = Variable<int>(contestCount);
    map['is_bolao'] = Variable<bool>(isBolao);
    map['total_shares'] = Variable<int>(totalShares);
    map['my_shares'] = Variable<int>(myShares);
    map['amount_paid'] = Variable<double>(amountPaid);
    map['created_at_iso'] = Variable<String>(createdAtIso);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  TicketsTableCompanion toCompanion(bool nullToAbsent) {
    return TicketsTableCompanion(
      id: Value(id),
      gameType: Value(gameType),
      title: title == null && nullToAbsent
          ? const Value.absent()
          : Value(title),
      startContest: Value(startContest),
      contestCount: Value(contestCount),
      isBolao: Value(isBolao),
      totalShares: Value(totalShares),
      myShares: Value(myShares),
      amountPaid: Value(amountPaid),
      createdAtIso: Value(createdAtIso),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory TicketsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TicketsTableData(
      id: serializer.fromJson<String>(json['id']),
      gameType: serializer.fromJson<String>(json['gameType']),
      title: serializer.fromJson<String?>(json['title']),
      startContest: serializer.fromJson<int>(json['startContest']),
      contestCount: serializer.fromJson<int>(json['contestCount']),
      isBolao: serializer.fromJson<bool>(json['isBolao']),
      totalShares: serializer.fromJson<int>(json['totalShares']),
      myShares: serializer.fromJson<int>(json['myShares']),
      amountPaid: serializer.fromJson<double>(json['amountPaid']),
      createdAtIso: serializer.fromJson<String>(json['createdAtIso']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'gameType': serializer.toJson<String>(gameType),
      'title': serializer.toJson<String?>(title),
      'startContest': serializer.toJson<int>(startContest),
      'contestCount': serializer.toJson<int>(contestCount),
      'isBolao': serializer.toJson<bool>(isBolao),
      'totalShares': serializer.toJson<int>(totalShares),
      'myShares': serializer.toJson<int>(myShares),
      'amountPaid': serializer.toJson<double>(amountPaid),
      'createdAtIso': serializer.toJson<String>(createdAtIso),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  TicketsTableData copyWith({
    String? id,
    String? gameType,
    Value<String?> title = const Value.absent(),
    int? startContest,
    int? contestCount,
    bool? isBolao,
    int? totalShares,
    int? myShares,
    double? amountPaid,
    String? createdAtIso,
    Value<String?> notes = const Value.absent(),
  }) => TicketsTableData(
    id: id ?? this.id,
    gameType: gameType ?? this.gameType,
    title: title.present ? title.value : this.title,
    startContest: startContest ?? this.startContest,
    contestCount: contestCount ?? this.contestCount,
    isBolao: isBolao ?? this.isBolao,
    totalShares: totalShares ?? this.totalShares,
    myShares: myShares ?? this.myShares,
    amountPaid: amountPaid ?? this.amountPaid,
    createdAtIso: createdAtIso ?? this.createdAtIso,
    notes: notes.present ? notes.value : this.notes,
  );
  TicketsTableData copyWithCompanion(TicketsTableCompanion data) {
    return TicketsTableData(
      id: data.id.present ? data.id.value : this.id,
      gameType: data.gameType.present ? data.gameType.value : this.gameType,
      title: data.title.present ? data.title.value : this.title,
      startContest: data.startContest.present
          ? data.startContest.value
          : this.startContest,
      contestCount: data.contestCount.present
          ? data.contestCount.value
          : this.contestCount,
      isBolao: data.isBolao.present ? data.isBolao.value : this.isBolao,
      totalShares: data.totalShares.present
          ? data.totalShares.value
          : this.totalShares,
      myShares: data.myShares.present ? data.myShares.value : this.myShares,
      amountPaid: data.amountPaid.present
          ? data.amountPaid.value
          : this.amountPaid,
      createdAtIso: data.createdAtIso.present
          ? data.createdAtIso.value
          : this.createdAtIso,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TicketsTableData(')
          ..write('id: $id, ')
          ..write('gameType: $gameType, ')
          ..write('title: $title, ')
          ..write('startContest: $startContest, ')
          ..write('contestCount: $contestCount, ')
          ..write('isBolao: $isBolao, ')
          ..write('totalShares: $totalShares, ')
          ..write('myShares: $myShares, ')
          ..write('amountPaid: $amountPaid, ')
          ..write('createdAtIso: $createdAtIso, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    gameType,
    title,
    startContest,
    contestCount,
    isBolao,
    totalShares,
    myShares,
    amountPaid,
    createdAtIso,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TicketsTableData &&
          other.id == this.id &&
          other.gameType == this.gameType &&
          other.title == this.title &&
          other.startContest == this.startContest &&
          other.contestCount == this.contestCount &&
          other.isBolao == this.isBolao &&
          other.totalShares == this.totalShares &&
          other.myShares == this.myShares &&
          other.amountPaid == this.amountPaid &&
          other.createdAtIso == this.createdAtIso &&
          other.notes == this.notes);
}

class TicketsTableCompanion extends UpdateCompanion<TicketsTableData> {
  final Value<String> id;
  final Value<String> gameType;
  final Value<String?> title;
  final Value<int> startContest;
  final Value<int> contestCount;
  final Value<bool> isBolao;
  final Value<int> totalShares;
  final Value<int> myShares;
  final Value<double> amountPaid;
  final Value<String> createdAtIso;
  final Value<String?> notes;
  final Value<int> rowid;
  const TicketsTableCompanion({
    this.id = const Value.absent(),
    this.gameType = const Value.absent(),
    this.title = const Value.absent(),
    this.startContest = const Value.absent(),
    this.contestCount = const Value.absent(),
    this.isBolao = const Value.absent(),
    this.totalShares = const Value.absent(),
    this.myShares = const Value.absent(),
    this.amountPaid = const Value.absent(),
    this.createdAtIso = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TicketsTableCompanion.insert({
    required String id,
    this.gameType = const Value.absent(),
    this.title = const Value.absent(),
    required int startContest,
    required int contestCount,
    required bool isBolao,
    required int totalShares,
    required int myShares,
    required double amountPaid,
    required String createdAtIso,
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startContest = Value(startContest),
       contestCount = Value(contestCount),
       isBolao = Value(isBolao),
       totalShares = Value(totalShares),
       myShares = Value(myShares),
       amountPaid = Value(amountPaid),
       createdAtIso = Value(createdAtIso);
  static Insertable<TicketsTableData> custom({
    Expression<String>? id,
    Expression<String>? gameType,
    Expression<String>? title,
    Expression<int>? startContest,
    Expression<int>? contestCount,
    Expression<bool>? isBolao,
    Expression<int>? totalShares,
    Expression<int>? myShares,
    Expression<double>? amountPaid,
    Expression<String>? createdAtIso,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gameType != null) 'game_type': gameType,
      if (title != null) 'title': title,
      if (startContest != null) 'start_contest': startContest,
      if (contestCount != null) 'contest_count': contestCount,
      if (isBolao != null) 'is_bolao': isBolao,
      if (totalShares != null) 'total_shares': totalShares,
      if (myShares != null) 'my_shares': myShares,
      if (amountPaid != null) 'amount_paid': amountPaid,
      if (createdAtIso != null) 'created_at_iso': createdAtIso,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TicketsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? gameType,
    Value<String?>? title,
    Value<int>? startContest,
    Value<int>? contestCount,
    Value<bool>? isBolao,
    Value<int>? totalShares,
    Value<int>? myShares,
    Value<double>? amountPaid,
    Value<String>? createdAtIso,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return TicketsTableCompanion(
      id: id ?? this.id,
      gameType: gameType ?? this.gameType,
      title: title ?? this.title,
      startContest: startContest ?? this.startContest,
      contestCount: contestCount ?? this.contestCount,
      isBolao: isBolao ?? this.isBolao,
      totalShares: totalShares ?? this.totalShares,
      myShares: myShares ?? this.myShares,
      amountPaid: amountPaid ?? this.amountPaid,
      createdAtIso: createdAtIso ?? this.createdAtIso,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (gameType.present) {
      map['game_type'] = Variable<String>(gameType.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startContest.present) {
      map['start_contest'] = Variable<int>(startContest.value);
    }
    if (contestCount.present) {
      map['contest_count'] = Variable<int>(contestCount.value);
    }
    if (isBolao.present) {
      map['is_bolao'] = Variable<bool>(isBolao.value);
    }
    if (totalShares.present) {
      map['total_shares'] = Variable<int>(totalShares.value);
    }
    if (myShares.present) {
      map['my_shares'] = Variable<int>(myShares.value);
    }
    if (amountPaid.present) {
      map['amount_paid'] = Variable<double>(amountPaid.value);
    }
    if (createdAtIso.present) {
      map['created_at_iso'] = Variable<String>(createdAtIso.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TicketsTableCompanion(')
          ..write('id: $id, ')
          ..write('gameType: $gameType, ')
          ..write('title: $title, ')
          ..write('startContest: $startContest, ')
          ..write('contestCount: $contestCount, ')
          ..write('isBolao: $isBolao, ')
          ..write('totalShares: $totalShares, ')
          ..write('myShares: $myShares, ')
          ..write('amountPaid: $amountPaid, ')
          ..write('createdAtIso: $createdAtIso, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TicketGamesTableTable extends TicketGamesTable
    with TableInfo<$TicketGamesTableTable, TicketGamesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TicketGamesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ticketIdMeta = const VerificationMeta(
    'ticketId',
  );
  @override
  late final GeneratedColumn<String> ticketId = GeneratedColumn<String>(
    'ticket_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tickets (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _numbersJsonMeta = const VerificationMeta(
    'numbersJson',
  );
  @override
  late final GeneratedColumn<String> numbersJson = GeneratedColumn<String>(
    'numbers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    ticketId,
    numbersJson,
    label,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ticket_games';
  @override
  VerificationContext validateIntegrity(
    Insertable<TicketGamesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ticket_id')) {
      context.handle(
        _ticketIdMeta,
        ticketId.isAcceptableOrUnknown(data['ticket_id']!, _ticketIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ticketIdMeta);
    }
    if (data.containsKey('numbers_json')) {
      context.handle(
        _numbersJsonMeta,
        numbersJson.isAcceptableOrUnknown(
          data['numbers_json']!,
          _numbersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_numbersJsonMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TicketGamesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TicketGamesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      ticketId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ticket_id'],
      )!,
      numbersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numbers_json'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $TicketGamesTableTable createAlias(String alias) {
    return $TicketGamesTableTable(attachedDatabase, alias);
  }
}

class TicketGamesTableData extends DataClass
    implements Insertable<TicketGamesTableData> {
  final String id;
  final String ticketId;
  final String numbersJson;
  final String? label;
  final int sortOrder;
  const TicketGamesTableData({
    required this.id,
    required this.ticketId,
    required this.numbersJson,
    this.label,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['ticket_id'] = Variable<String>(ticketId);
    map['numbers_json'] = Variable<String>(numbersJson);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  TicketGamesTableCompanion toCompanion(bool nullToAbsent) {
    return TicketGamesTableCompanion(
      id: Value(id),
      ticketId: Value(ticketId),
      numbersJson: Value(numbersJson),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      sortOrder: Value(sortOrder),
    );
  }

  factory TicketGamesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TicketGamesTableData(
      id: serializer.fromJson<String>(json['id']),
      ticketId: serializer.fromJson<String>(json['ticketId']),
      numbersJson: serializer.fromJson<String>(json['numbersJson']),
      label: serializer.fromJson<String?>(json['label']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ticketId': serializer.toJson<String>(ticketId),
      'numbersJson': serializer.toJson<String>(numbersJson),
      'label': serializer.toJson<String?>(label),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  TicketGamesTableData copyWith({
    String? id,
    String? ticketId,
    String? numbersJson,
    Value<String?> label = const Value.absent(),
    int? sortOrder,
  }) => TicketGamesTableData(
    id: id ?? this.id,
    ticketId: ticketId ?? this.ticketId,
    numbersJson: numbersJson ?? this.numbersJson,
    label: label.present ? label.value : this.label,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  TicketGamesTableData copyWithCompanion(TicketGamesTableCompanion data) {
    return TicketGamesTableData(
      id: data.id.present ? data.id.value : this.id,
      ticketId: data.ticketId.present ? data.ticketId.value : this.ticketId,
      numbersJson: data.numbersJson.present
          ? data.numbersJson.value
          : this.numbersJson,
      label: data.label.present ? data.label.value : this.label,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TicketGamesTableData(')
          ..write('id: $id, ')
          ..write('ticketId: $ticketId, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('label: $label, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, ticketId, numbersJson, label, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TicketGamesTableData &&
          other.id == this.id &&
          other.ticketId == this.ticketId &&
          other.numbersJson == this.numbersJson &&
          other.label == this.label &&
          other.sortOrder == this.sortOrder);
}

class TicketGamesTableCompanion extends UpdateCompanion<TicketGamesTableData> {
  final Value<String> id;
  final Value<String> ticketId;
  final Value<String> numbersJson;
  final Value<String?> label;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const TicketGamesTableCompanion({
    this.id = const Value.absent(),
    this.ticketId = const Value.absent(),
    this.numbersJson = const Value.absent(),
    this.label = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TicketGamesTableCompanion.insert({
    required String id,
    required String ticketId,
    required String numbersJson,
    this.label = const Value.absent(),
    required int sortOrder,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       ticketId = Value(ticketId),
       numbersJson = Value(numbersJson),
       sortOrder = Value(sortOrder);
  static Insertable<TicketGamesTableData> custom({
    Expression<String>? id,
    Expression<String>? ticketId,
    Expression<String>? numbersJson,
    Expression<String>? label,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ticketId != null) 'ticket_id': ticketId,
      if (numbersJson != null) 'numbers_json': numbersJson,
      if (label != null) 'label': label,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TicketGamesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? ticketId,
    Value<String>? numbersJson,
    Value<String?>? label,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return TicketGamesTableCompanion(
      id: id ?? this.id,
      ticketId: ticketId ?? this.ticketId,
      numbersJson: numbersJson ?? this.numbersJson,
      label: label ?? this.label,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ticketId.present) {
      map['ticket_id'] = Variable<String>(ticketId.value);
    }
    if (numbersJson.present) {
      map['numbers_json'] = Variable<String>(numbersJson.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TicketGamesTableCompanion(')
          ..write('id: $id, ')
          ..write('ticketId: $ticketId, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('label: $label, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FavoriteGamesTableTable extends FavoriteGamesTable
    with TableInfo<$FavoriteGamesTableTable, FavoriteGamesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoriteGamesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _gameTypeMeta = const VerificationMeta(
    'gameType',
  );
  @override
  late final GeneratedColumn<String> gameType = GeneratedColumn<String>(
    'game_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('megasena'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numbersJsonMeta = const VerificationMeta(
    'numbersJson',
  );
  @override
  late final GeneratedColumn<String> numbersJson = GeneratedColumn<String>(
    'numbers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtIsoMeta = const VerificationMeta(
    'createdAtIso',
  );
  @override
  late final GeneratedColumn<String> createdAtIso = GeneratedColumn<String>(
    'created_at_iso',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    gameType,
    name,
    numbersJson,
    createdAtIso,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorite_games';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoriteGamesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('game_type')) {
      context.handle(
        _gameTypeMeta,
        gameType.isAcceptableOrUnknown(data['game_type']!, _gameTypeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('numbers_json')) {
      context.handle(
        _numbersJsonMeta,
        numbersJson.isAcceptableOrUnknown(
          data['numbers_json']!,
          _numbersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_numbersJsonMeta);
    }
    if (data.containsKey('created_at_iso')) {
      context.handle(
        _createdAtIsoMeta,
        createdAtIso.isAcceptableOrUnknown(
          data['created_at_iso']!,
          _createdAtIsoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtIsoMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FavoriteGamesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteGamesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      gameType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}game_type'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      numbersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numbers_json'],
      )!,
      createdAtIso: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at_iso'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $FavoriteGamesTableTable createAlias(String alias) {
    return $FavoriteGamesTableTable(attachedDatabase, alias);
  }
}

class FavoriteGamesTableData extends DataClass
    implements Insertable<FavoriteGamesTableData> {
  final String id;
  final String gameType;
  final String name;
  final String numbersJson;
  final String createdAtIso;
  final String? notes;
  const FavoriteGamesTableData({
    required this.id,
    required this.gameType,
    required this.name,
    required this.numbersJson,
    required this.createdAtIso,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['game_type'] = Variable<String>(gameType);
    map['name'] = Variable<String>(name);
    map['numbers_json'] = Variable<String>(numbersJson);
    map['created_at_iso'] = Variable<String>(createdAtIso);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  FavoriteGamesTableCompanion toCompanion(bool nullToAbsent) {
    return FavoriteGamesTableCompanion(
      id: Value(id),
      gameType: Value(gameType),
      name: Value(name),
      numbersJson: Value(numbersJson),
      createdAtIso: Value(createdAtIso),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory FavoriteGamesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteGamesTableData(
      id: serializer.fromJson<String>(json['id']),
      gameType: serializer.fromJson<String>(json['gameType']),
      name: serializer.fromJson<String>(json['name']),
      numbersJson: serializer.fromJson<String>(json['numbersJson']),
      createdAtIso: serializer.fromJson<String>(json['createdAtIso']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'gameType': serializer.toJson<String>(gameType),
      'name': serializer.toJson<String>(name),
      'numbersJson': serializer.toJson<String>(numbersJson),
      'createdAtIso': serializer.toJson<String>(createdAtIso),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  FavoriteGamesTableData copyWith({
    String? id,
    String? gameType,
    String? name,
    String? numbersJson,
    String? createdAtIso,
    Value<String?> notes = const Value.absent(),
  }) => FavoriteGamesTableData(
    id: id ?? this.id,
    gameType: gameType ?? this.gameType,
    name: name ?? this.name,
    numbersJson: numbersJson ?? this.numbersJson,
    createdAtIso: createdAtIso ?? this.createdAtIso,
    notes: notes.present ? notes.value : this.notes,
  );
  FavoriteGamesTableData copyWithCompanion(FavoriteGamesTableCompanion data) {
    return FavoriteGamesTableData(
      id: data.id.present ? data.id.value : this.id,
      gameType: data.gameType.present ? data.gameType.value : this.gameType,
      name: data.name.present ? data.name.value : this.name,
      numbersJson: data.numbersJson.present
          ? data.numbersJson.value
          : this.numbersJson,
      createdAtIso: data.createdAtIso.present
          ? data.createdAtIso.value
          : this.createdAtIso,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteGamesTableData(')
          ..write('id: $id, ')
          ..write('gameType: $gameType, ')
          ..write('name: $name, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('createdAtIso: $createdAtIso, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, gameType, name, numbersJson, createdAtIso, notes);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteGamesTableData &&
          other.id == this.id &&
          other.gameType == this.gameType &&
          other.name == this.name &&
          other.numbersJson == this.numbersJson &&
          other.createdAtIso == this.createdAtIso &&
          other.notes == this.notes);
}

class FavoriteGamesTableCompanion
    extends UpdateCompanion<FavoriteGamesTableData> {
  final Value<String> id;
  final Value<String> gameType;
  final Value<String> name;
  final Value<String> numbersJson;
  final Value<String> createdAtIso;
  final Value<String?> notes;
  final Value<int> rowid;
  const FavoriteGamesTableCompanion({
    this.id = const Value.absent(),
    this.gameType = const Value.absent(),
    this.name = const Value.absent(),
    this.numbersJson = const Value.absent(),
    this.createdAtIso = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoriteGamesTableCompanion.insert({
    required String id,
    this.gameType = const Value.absent(),
    required String name,
    required String numbersJson,
    required String createdAtIso,
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       numbersJson = Value(numbersJson),
       createdAtIso = Value(createdAtIso);
  static Insertable<FavoriteGamesTableData> custom({
    Expression<String>? id,
    Expression<String>? gameType,
    Expression<String>? name,
    Expression<String>? numbersJson,
    Expression<String>? createdAtIso,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (gameType != null) 'game_type': gameType,
      if (name != null) 'name': name,
      if (numbersJson != null) 'numbers_json': numbersJson,
      if (createdAtIso != null) 'created_at_iso': createdAtIso,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoriteGamesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? gameType,
    Value<String>? name,
    Value<String>? numbersJson,
    Value<String>? createdAtIso,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return FavoriteGamesTableCompanion(
      id: id ?? this.id,
      gameType: gameType ?? this.gameType,
      name: name ?? this.name,
      numbersJson: numbersJson ?? this.numbersJson,
      createdAtIso: createdAtIso ?? this.createdAtIso,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (gameType.present) {
      map['game_type'] = Variable<String>(gameType.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (numbersJson.present) {
      map['numbers_json'] = Variable<String>(numbersJson.value);
    }
    if (createdAtIso.present) {
      map['created_at_iso'] = Variable<String>(createdAtIso.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteGamesTableCompanion(')
          ..write('id: $id, ')
          ..write('gameType: $gameType, ')
          ..write('name: $name, ')
          ..write('numbersJson: $numbersJson, ')
          ..write('createdAtIso: $createdAtIso, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTableTable extends AppSettingsTable
    with TableInfo<$AppSettingsTableTable, AppSettingsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSettingsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsTableData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTableTable createAlias(String alias) {
    return $AppSettingsTableTable(attachedDatabase, alias);
  }
}

class AppSettingsTableData extends DataClass
    implements Insertable<AppSettingsTableData> {
  final String key;
  final String value;
  const AppSettingsTableData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsTableCompanion(key: Value(key), value: Value(value));
  }

  factory AppSettingsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsTableData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSettingsTableData copyWith({String? key, String? value}) =>
      AppSettingsTableData(key: key ?? this.key, value: value ?? this.value);
  AppSettingsTableData copyWithCompanion(AppSettingsTableCompanion data) {
    return AppSettingsTableData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsTableData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsTableData &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsTableCompanion extends UpdateCompanion<AppSettingsTableData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsTableCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSettingsTableData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DrawsTableTable drawsTable = $DrawsTableTable(this);
  late final $TicketsTableTable ticketsTable = $TicketsTableTable(this);
  late final $TicketGamesTableTable ticketGamesTable = $TicketGamesTableTable(
    this,
  );
  late final $FavoriteGamesTableTable favoriteGamesTable =
      $FavoriteGamesTableTable(this);
  late final $AppSettingsTableTable appSettingsTable = $AppSettingsTableTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    drawsTable,
    ticketsTable,
    ticketGamesTable,
    favoriteGamesTable,
    appSettingsTable,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'tickets',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('ticket_games', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$DrawsTableTableCreateCompanionBuilder = DrawsTableCompanion Function({
  Value<String> gameType,
  required int contestNumber,
  required String numbersJson,
  Value<String?> secondaryNumbersJson,
  Value<String?> drawOrderJson,
  Value<String?> drawDateIso,
  required String source,
  Value<bool?> accumulated,
  Value<double?> senaPrize,
  Value<double?> quinaPrize,
  Value<double?> quadraPrize,
  Value<int?> senaWinners,
  Value<int?> quinaWinners,
  Value<int?> quadraWinners,
  Value<String?> prizeTiersJson,
  Value<String?> secondaryPrizeTiersJson,
  Value<int?> nextContestNumber,
  Value<String?> nextDrawDateIso,
  Value<double?> estimatedNextPrize,
  Value<double?> accumulatedNextPrize,
  required String updatedAtIso,
  Value<int> rowid,
});
typedef $$DrawsTableTableUpdateCompanionBuilder = DrawsTableCompanion Function({
  Value<String> gameType,
  Value<int> contestNumber,
  Value<String> numbersJson,
  Value<String?> secondaryNumbersJson,
  Value<String?> drawOrderJson,
  Value<String?> drawDateIso,
  Value<String> source,
  Value<bool?> accumulated,
  Value<double?> senaPrize,
  Value<double?> quinaPrize,
  Value<double?> quadraPrize,
  Value<int?> senaWinners,
  Value<int?> quinaWinners,
  Value<int?> quadraWinners,
  Value<String?> prizeTiersJson,
  Value<String?> secondaryPrizeTiersJson,
  Value<int?> nextContestNumber,
  Value<String?> nextDrawDateIso,
  Value<double?> estimatedNextPrize,
  Value<double?> accumulatedNextPrize,
  Value<String> updatedAtIso,
  Value<int> rowid,
});

class $$DrawsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DrawsTableTable> {
  $$DrawsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contestNumber => $composableBuilder(
    column: $table.contestNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secondaryNumbersJson => $composableBuilder(
    column: $table.secondaryNumbersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get drawOrderJson => $composableBuilder(
    column: $table.drawOrderJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get drawDateIso => $composableBuilder(
    column: $table.drawDateIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get accumulated => $composableBuilder(
    column: $table.accumulated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get senaPrize => $composableBuilder(
    column: $table.senaPrize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quinaPrize => $composableBuilder(
    column: $table.quinaPrize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quadraPrize => $composableBuilder(
    column: $table.quadraPrize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get senaWinners => $composableBuilder(
    column: $table.senaWinners,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quinaWinners => $composableBuilder(
    column: $table.quinaWinners,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quadraWinners => $composableBuilder(
    column: $table.quadraWinners,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prizeTiersJson => $composableBuilder(
    column: $table.prizeTiersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secondaryPrizeTiersJson => $composableBuilder(
    column: $table.secondaryPrizeTiersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextContestNumber => $composableBuilder(
    column: $table.nextContestNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextDrawDateIso => $composableBuilder(
    column: $table.nextDrawDateIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get estimatedNextPrize => $composableBuilder(
    column: $table.estimatedNextPrize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accumulatedNextPrize => $composableBuilder(
    column: $table.accumulatedNextPrize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAtIso => $composableBuilder(
    column: $table.updatedAtIso,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DrawsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DrawsTableTable> {
  $$DrawsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contestNumber => $composableBuilder(
    column: $table.contestNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secondaryNumbersJson => $composableBuilder(
    column: $table.secondaryNumbersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get drawOrderJson => $composableBuilder(
    column: $table.drawOrderJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get drawDateIso => $composableBuilder(
    column: $table.drawDateIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get accumulated => $composableBuilder(
    column: $table.accumulated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get senaPrize => $composableBuilder(
    column: $table.senaPrize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quinaPrize => $composableBuilder(
    column: $table.quinaPrize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quadraPrize => $composableBuilder(
    column: $table.quadraPrize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get senaWinners => $composableBuilder(
    column: $table.senaWinners,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quinaWinners => $composableBuilder(
    column: $table.quinaWinners,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quadraWinners => $composableBuilder(
    column: $table.quadraWinners,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prizeTiersJson => $composableBuilder(
    column: $table.prizeTiersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secondaryPrizeTiersJson => $composableBuilder(
    column: $table.secondaryPrizeTiersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextContestNumber => $composableBuilder(
    column: $table.nextContestNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextDrawDateIso => $composableBuilder(
    column: $table.nextDrawDateIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get estimatedNextPrize => $composableBuilder(
    column: $table.estimatedNextPrize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accumulatedNextPrize => $composableBuilder(
    column: $table.accumulatedNextPrize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAtIso => $composableBuilder(
    column: $table.updatedAtIso,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DrawsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DrawsTableTable> {
  $$DrawsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get gameType =>
      $composableBuilder(column: $table.gameType, builder: (column) => column);

  GeneratedColumn<int> get contestNumber => $composableBuilder(
    column: $table.contestNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get secondaryNumbersJson => $composableBuilder(
    column: $table.secondaryNumbersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get drawOrderJson => $composableBuilder(
    column: $table.drawOrderJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get drawDateIso => $composableBuilder(
    column: $table.drawDateIso,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get accumulated => $composableBuilder(
    column: $table.accumulated,
    builder: (column) => column,
  );

  GeneratedColumn<double> get senaPrize =>
      $composableBuilder(column: $table.senaPrize, builder: (column) => column);

  GeneratedColumn<double> get quinaPrize => $composableBuilder(
    column: $table.quinaPrize,
    builder: (column) => column,
  );

  GeneratedColumn<double> get quadraPrize => $composableBuilder(
    column: $table.quadraPrize,
    builder: (column) => column,
  );

  GeneratedColumn<int> get senaWinners => $composableBuilder(
    column: $table.senaWinners,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quinaWinners => $composableBuilder(
    column: $table.quinaWinners,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quadraWinners => $composableBuilder(
    column: $table.quadraWinners,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prizeTiersJson => $composableBuilder(
    column: $table.prizeTiersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get secondaryPrizeTiersJson => $composableBuilder(
    column: $table.secondaryPrizeTiersJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextContestNumber => $composableBuilder(
    column: $table.nextContestNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextDrawDateIso => $composableBuilder(
    column: $table.nextDrawDateIso,
    builder: (column) => column,
  );

  GeneratedColumn<double> get estimatedNextPrize => $composableBuilder(
    column: $table.estimatedNextPrize,
    builder: (column) => column,
  );

  GeneratedColumn<double> get accumulatedNextPrize => $composableBuilder(
    column: $table.accumulatedNextPrize,
    builder: (column) => column,
  );

  GeneratedColumn<String> get updatedAtIso => $composableBuilder(
    column: $table.updatedAtIso,
    builder: (column) => column,
  );
}

class $$DrawsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DrawsTableTable,
          DrawsTableData,
          $$DrawsTableTableFilterComposer,
          $$DrawsTableTableOrderingComposer,
          $$DrawsTableTableAnnotationComposer,
          $$DrawsTableTableCreateCompanionBuilder,
          $$DrawsTableTableUpdateCompanionBuilder,
          (
            DrawsTableData,
            BaseReferences<_$AppDatabase, $DrawsTableTable, DrawsTableData>,
          ),
          DrawsTableData,
          PrefetchHooks Function()
        > {
  $$DrawsTableTableTableManager(_$AppDatabase db, $DrawsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DrawsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DrawsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DrawsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> gameType = const Value.absent(),
                Value<int> contestNumber = const Value.absent(),
                Value<String> numbersJson = const Value.absent(),
                Value<String?> secondaryNumbersJson = const Value.absent(),
                Value<String?> drawOrderJson = const Value.absent(),
                Value<String?> drawDateIso = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool?> accumulated = const Value.absent(),
                Value<double?> senaPrize = const Value.absent(),
                Value<double?> quinaPrize = const Value.absent(),
                Value<double?> quadraPrize = const Value.absent(),
                Value<int?> senaWinners = const Value.absent(),
                Value<int?> quinaWinners = const Value.absent(),
                Value<int?> quadraWinners = const Value.absent(),
                Value<String?> prizeTiersJson = const Value.absent(),
                Value<String?> secondaryPrizeTiersJson = const Value.absent(),
                Value<int?> nextContestNumber = const Value.absent(),
                Value<String?> nextDrawDateIso = const Value.absent(),
                Value<double?> estimatedNextPrize = const Value.absent(),
                Value<double?> accumulatedNextPrize = const Value.absent(),
                Value<String> updatedAtIso = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DrawsTableCompanion(
                gameType: gameType,
                contestNumber: contestNumber,
                numbersJson: numbersJson,
                secondaryNumbersJson: secondaryNumbersJson,
                drawOrderJson: drawOrderJson,
                drawDateIso: drawDateIso,
                source: source,
                accumulated: accumulated,
                senaPrize: senaPrize,
                quinaPrize: quinaPrize,
                quadraPrize: quadraPrize,
                senaWinners: senaWinners,
                quinaWinners: quinaWinners,
                quadraWinners: quadraWinners,
                prizeTiersJson: prizeTiersJson,
                secondaryPrizeTiersJson: secondaryPrizeTiersJson,
                nextContestNumber: nextContestNumber,
                nextDrawDateIso: nextDrawDateIso,
                estimatedNextPrize: estimatedNextPrize,
                accumulatedNextPrize: accumulatedNextPrize,
                updatedAtIso: updatedAtIso,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> gameType = const Value.absent(),
                required int contestNumber,
                required String numbersJson,
                Value<String?> secondaryNumbersJson = const Value.absent(),
                Value<String?> drawOrderJson = const Value.absent(),
                Value<String?> drawDateIso = const Value.absent(),
                required String source,
                Value<bool?> accumulated = const Value.absent(),
                Value<double?> senaPrize = const Value.absent(),
                Value<double?> quinaPrize = const Value.absent(),
                Value<double?> quadraPrize = const Value.absent(),
                Value<int?> senaWinners = const Value.absent(),
                Value<int?> quinaWinners = const Value.absent(),
                Value<int?> quadraWinners = const Value.absent(),
                Value<String?> prizeTiersJson = const Value.absent(),
                Value<String?> secondaryPrizeTiersJson = const Value.absent(),
                Value<int?> nextContestNumber = const Value.absent(),
                Value<String?> nextDrawDateIso = const Value.absent(),
                Value<double?> estimatedNextPrize = const Value.absent(),
                Value<double?> accumulatedNextPrize = const Value.absent(),
                required String updatedAtIso,
                Value<int> rowid = const Value.absent(),
              }) => DrawsTableCompanion.insert(
                gameType: gameType,
                contestNumber: contestNumber,
                numbersJson: numbersJson,
                secondaryNumbersJson: secondaryNumbersJson,
                drawOrderJson: drawOrderJson,
                drawDateIso: drawDateIso,
                source: source,
                accumulated: accumulated,
                senaPrize: senaPrize,
                quinaPrize: quinaPrize,
                quadraPrize: quadraPrize,
                senaWinners: senaWinners,
                quinaWinners: quinaWinners,
                quadraWinners: quadraWinners,
                prizeTiersJson: prizeTiersJson,
                secondaryPrizeTiersJson: secondaryPrizeTiersJson,
                nextContestNumber: nextContestNumber,
                nextDrawDateIso: nextDrawDateIso,
                estimatedNextPrize: estimatedNextPrize,
                accumulatedNextPrize: accumulatedNextPrize,
                updatedAtIso: updatedAtIso,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DrawsTableTable, DrawsTableData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DrawsTableTable,
                    DrawsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DrawsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DrawsTableTable,
      DrawsTableData,
      $$DrawsTableTableFilterComposer,
      $$DrawsTableTableOrderingComposer,
      $$DrawsTableTableAnnotationComposer,
      $$DrawsTableTableCreateCompanionBuilder,
      $$DrawsTableTableUpdateCompanionBuilder,
      (
        DrawsTableData,
        BaseReferences<_$AppDatabase, $DrawsTableTable, DrawsTableData>,
      ),
      DrawsTableData,
      PrefetchHooks Function()
    >;
typedef $$TicketsTableTableCreateCompanionBuilder =
    TicketsTableCompanion Function({
      required String id,
      Value<String> gameType,
      Value<String?> title,
      required int startContest,
      required int contestCount,
      required bool isBolao,
      required int totalShares,
      required int myShares,
      required double amountPaid,
      required String createdAtIso,
      Value<String?> notes,
      Value<int> rowid,
    });
typedef $$TicketsTableTableUpdateCompanionBuilder =
    TicketsTableCompanion Function({
      Value<String> id,
      Value<String> gameType,
      Value<String?> title,
      Value<int> startContest,
      Value<int> contestCount,
      Value<bool> isBolao,
      Value<int> totalShares,
      Value<int> myShares,
      Value<double> amountPaid,
      Value<String> createdAtIso,
      Value<String?> notes,
      Value<int> rowid,
    });

final class $$TicketsTableTableReferences
    extends
        BaseReferences<_$AppDatabase, $TicketsTableTable, TicketsTableData> {
  $$TicketsTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$TicketGamesTableTable, List<TicketGamesTableData>>
  _ticketGamesTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.ticketGamesTable,
    aliasName: 'tickets__id__ticket_games__ticket_id',
  );

  $$TicketGamesTableTableProcessedTableManager get ticketGamesTableRefs {
    final manager = $$TicketGamesTableTableTableManager(
      $_db,
      $_db.ticketGamesTable,
    ).filter((f) => f.ticketId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _ticketGamesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TicketsTableTableFilterComposer
    extends Composer<_$AppDatabase, $TicketsTableTable> {
  $$TicketsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startContest => $composableBuilder(
    column: $table.startContest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get contestCount => $composableBuilder(
    column: $table.contestCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBolao => $composableBuilder(
    column: $table.isBolao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalShares => $composableBuilder(
    column: $table.totalShares,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get myShares => $composableBuilder(
    column: $table.myShares,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> ticketGamesTableRefs(
    Expression<bool> Function($$TicketGamesTableTableFilterComposer f) f,
  ) {
    final $$TicketGamesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ticketGamesTable,
      getReferencedColumn: (t) => t.ticketId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TicketGamesTableTableFilterComposer(
            $db: $db,
            $table: $db.ticketGamesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TicketsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TicketsTableTable> {
  $$TicketsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startContest => $composableBuilder(
    column: $table.startContest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get contestCount => $composableBuilder(
    column: $table.contestCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBolao => $composableBuilder(
    column: $table.isBolao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalShares => $composableBuilder(
    column: $table.totalShares,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get myShares => $composableBuilder(
    column: $table.myShares,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TicketsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TicketsTableTable> {
  $$TicketsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gameType =>
      $composableBuilder(column: $table.gameType, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get startContest => $composableBuilder(
    column: $table.startContest,
    builder: (column) => column,
  );

  GeneratedColumn<int> get contestCount => $composableBuilder(
    column: $table.contestCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBolao =>
      $composableBuilder(column: $table.isBolao, builder: (column) => column);

  GeneratedColumn<int> get totalShares => $composableBuilder(
    column: $table.totalShares,
    builder: (column) => column,
  );

  GeneratedColumn<int> get myShares =>
      $composableBuilder(column: $table.myShares, builder: (column) => column);

  GeneratedColumn<double> get amountPaid => $composableBuilder(
    column: $table.amountPaid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  Expression<T> ticketGamesTableRefs<T extends Object>(
    Expression<T> Function($$TicketGamesTableTableAnnotationComposer a) f,
  ) {
    final $$TicketGamesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ticketGamesTable,
      getReferencedColumn: (t) => t.ticketId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TicketGamesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.ticketGamesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TicketsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TicketsTableTable,
          TicketsTableData,
          $$TicketsTableTableFilterComposer,
          $$TicketsTableTableOrderingComposer,
          $$TicketsTableTableAnnotationComposer,
          $$TicketsTableTableCreateCompanionBuilder,
          $$TicketsTableTableUpdateCompanionBuilder,
          (TicketsTableData, $$TicketsTableTableReferences),
          TicketsTableData,
          PrefetchHooks Function({bool ticketGamesTableRefs})
        > {
  $$TicketsTableTableTableManager(_$AppDatabase db, $TicketsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TicketsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TicketsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TicketsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> gameType = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<int> startContest = const Value.absent(),
                Value<int> contestCount = const Value.absent(),
                Value<bool> isBolao = const Value.absent(),
                Value<int> totalShares = const Value.absent(),
                Value<int> myShares = const Value.absent(),
                Value<double> amountPaid = const Value.absent(),
                Value<String> createdAtIso = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TicketsTableCompanion(
                id: id,
                gameType: gameType,
                title: title,
                startContest: startContest,
                contestCount: contestCount,
                isBolao: isBolao,
                totalShares: totalShares,
                myShares: myShares,
                amountPaid: amountPaid,
                createdAtIso: createdAtIso,
                notes: notes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> gameType = const Value.absent(),
                Value<String?> title = const Value.absent(),
                required int startContest,
                required int contestCount,
                required bool isBolao,
                required int totalShares,
                required int myShares,
                required double amountPaid,
                required String createdAtIso,
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TicketsTableCompanion.insert(
                id: id,
                gameType: gameType,
                title: title,
                startContest: startContest,
                contestCount: contestCount,
                isBolao: isBolao,
                totalShares: totalShares,
                myShares: myShares,
                amountPaid: amountPaid,
                createdAtIso: createdAtIso,
                notes: notes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TicketsTableTable, TicketsTableData>(table),
                  $$TicketsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ticketGamesTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (ticketGamesTableRefs) db.ticketGamesTable,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (ticketGamesTableRefs)
                    await $_getPrefetchedDataByColumns<
                      TicketsTableData,
                      $TicketsTableTable,
                      TicketGamesTableData,
                      $TicketGamesTableTable
                    >(
                      currentTable: table,
                      referencedTable: $$TicketsTableTableReferences
                          ._ticketGamesTableRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$TicketsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).ticketGamesTableRefs,
                      currentColumn: 'id',
                      referencedColumn: 'ticket_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$TicketsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TicketsTableTable,
      TicketsTableData,
      $$TicketsTableTableFilterComposer,
      $$TicketsTableTableOrderingComposer,
      $$TicketsTableTableAnnotationComposer,
      $$TicketsTableTableCreateCompanionBuilder,
      $$TicketsTableTableUpdateCompanionBuilder,
      (TicketsTableData, $$TicketsTableTableReferences),
      TicketsTableData,
      PrefetchHooks Function({bool ticketGamesTableRefs})
    >;
typedef $$TicketGamesTableTableCreateCompanionBuilder =
    TicketGamesTableCompanion Function({
      required String id,
      required String ticketId,
      required String numbersJson,
      Value<String?> label,
      required int sortOrder,
      Value<int> rowid,
    });
typedef $$TicketGamesTableTableUpdateCompanionBuilder =
    TicketGamesTableCompanion Function({
      Value<String> id,
      Value<String> ticketId,
      Value<String> numbersJson,
      Value<String?> label,
      Value<int> sortOrder,
      Value<int> rowid,
    });

final class $$TicketGamesTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TicketGamesTableTable,
          TicketGamesTableData
        > {
  $$TicketGamesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $TicketsTableTable _ticketIdTable(_$AppDatabase db) =>
      db.ticketsTable.createAlias('ticket_games__ticket_id__tickets__id');

  $$TicketsTableTableProcessedTableManager get ticketId {
    final $_column = $_itemColumn<String>('ticket_id')!;

    final manager = $$TicketsTableTableTableManager(
      $_db,
      $_db.ticketsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ticketIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TicketGamesTableTableFilterComposer
    extends Composer<_$AppDatabase, $TicketGamesTableTable> {
  $$TicketGamesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$TicketsTableTableFilterComposer get ticketId {
    final $$TicketsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ticketId,
      referencedTable: $db.ticketsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TicketsTableTableFilterComposer(
            $db: $db,
            $table: $db.ticketsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TicketGamesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $TicketGamesTableTable> {
  $$TicketGamesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$TicketsTableTableOrderingComposer get ticketId {
    final $$TicketsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ticketId,
      referencedTable: $db.ticketsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TicketsTableTableOrderingComposer(
            $db: $db,
            $table: $db.ticketsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TicketGamesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $TicketGamesTableTable> {
  $$TicketGamesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$TicketsTableTableAnnotationComposer get ticketId {
    final $$TicketsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ticketId,
      referencedTable: $db.ticketsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TicketsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.ticketsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TicketGamesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TicketGamesTableTable,
          TicketGamesTableData,
          $$TicketGamesTableTableFilterComposer,
          $$TicketGamesTableTableOrderingComposer,
          $$TicketGamesTableTableAnnotationComposer,
          $$TicketGamesTableTableCreateCompanionBuilder,
          $$TicketGamesTableTableUpdateCompanionBuilder,
          (TicketGamesTableData, $$TicketGamesTableTableReferences),
          TicketGamesTableData,
          PrefetchHooks Function({bool ticketId})
        > {
  $$TicketGamesTableTableTableManager(
    _$AppDatabase db,
    $TicketGamesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TicketGamesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TicketGamesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TicketGamesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> ticketId = const Value.absent(),
                Value<String> numbersJson = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TicketGamesTableCompanion(
                id: id,
                ticketId: ticketId,
                numbersJson: numbersJson,
                label: label,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String ticketId,
                required String numbersJson,
                Value<String?> label = const Value.absent(),
                required int sortOrder,
                Value<int> rowid = const Value.absent(),
              }) => TicketGamesTableCompanion.insert(
                id: id,
                ticketId: ticketId,
                numbersJson: numbersJson,
                label: label,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TicketGamesTableTable, TicketGamesTableData>(
                    table,
                  ),
                  $$TicketGamesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({ticketId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (ticketId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ticketId,
                        referencedTable: $$TicketGamesTableTableReferences
                            ._ticketIdTable(db),
                        referencedColumn: $$TicketGamesTableTableReferences
                            ._ticketIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TicketGamesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TicketGamesTableTable,
      TicketGamesTableData,
      $$TicketGamesTableTableFilterComposer,
      $$TicketGamesTableTableOrderingComposer,
      $$TicketGamesTableTableAnnotationComposer,
      $$TicketGamesTableTableCreateCompanionBuilder,
      $$TicketGamesTableTableUpdateCompanionBuilder,
      (TicketGamesTableData, $$TicketGamesTableTableReferences),
      TicketGamesTableData,
      PrefetchHooks Function({bool ticketId})
    >;
typedef $$FavoriteGamesTableTableCreateCompanionBuilder =
    FavoriteGamesTableCompanion Function({
      required String id,
      Value<String> gameType,
      required String name,
      required String numbersJson,
      required String createdAtIso,
      Value<String?> notes,
      Value<int> rowid,
    });
typedef $$FavoriteGamesTableTableUpdateCompanionBuilder =
    FavoriteGamesTableCompanion Function({
      Value<String> id,
      Value<String> gameType,
      Value<String> name,
      Value<String> numbersJson,
      Value<String> createdAtIso,
      Value<String?> notes,
      Value<int> rowid,
    });

class $$FavoriteGamesTableTableFilterComposer
    extends Composer<_$AppDatabase, $FavoriteGamesTableTable> {
  $$FavoriteGamesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FavoriteGamesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $FavoriteGamesTableTable> {
  $$FavoriteGamesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gameType => $composableBuilder(
    column: $table.gameType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FavoriteGamesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavoriteGamesTableTable> {
  $$FavoriteGamesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get gameType =>
      $composableBuilder(column: $table.gameType, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get numbersJson => $composableBuilder(
    column: $table.numbersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAtIso => $composableBuilder(
    column: $table.createdAtIso,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);
}

class $$FavoriteGamesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavoriteGamesTableTable,
          FavoriteGamesTableData,
          $$FavoriteGamesTableTableFilterComposer,
          $$FavoriteGamesTableTableOrderingComposer,
          $$FavoriteGamesTableTableAnnotationComposer,
          $$FavoriteGamesTableTableCreateCompanionBuilder,
          $$FavoriteGamesTableTableUpdateCompanionBuilder,
          (
            FavoriteGamesTableData,
            BaseReferences<
              _$AppDatabase,
              $FavoriteGamesTableTable,
              FavoriteGamesTableData
            >,
          ),
          FavoriteGamesTableData,
          PrefetchHooks Function()
        > {
  $$FavoriteGamesTableTableTableManager(
    _$AppDatabase db,
    $FavoriteGamesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavoriteGamesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavoriteGamesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoriteGamesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> gameType = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> numbersJson = const Value.absent(),
                Value<String> createdAtIso = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteGamesTableCompanion(
                id: id,
                gameType: gameType,
                name: name,
                numbersJson: numbersJson,
                createdAtIso: createdAtIso,
                notes: notes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> gameType = const Value.absent(),
                required String name,
                required String numbersJson,
                required String createdAtIso,
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteGamesTableCompanion.insert(
                id: id,
                gameType: gameType,
                name: name,
                numbersJson: numbersJson,
                createdAtIso: createdAtIso,
                notes: notes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavoriteGamesTableTable, FavoriteGamesTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $FavoriteGamesTableTable,
                    FavoriteGamesTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavoriteGamesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavoriteGamesTableTable,
      FavoriteGamesTableData,
      $$FavoriteGamesTableTableFilterComposer,
      $$FavoriteGamesTableTableOrderingComposer,
      $$FavoriteGamesTableTableAnnotationComposer,
      $$FavoriteGamesTableTableCreateCompanionBuilder,
      $$FavoriteGamesTableTableUpdateCompanionBuilder,
      (
        FavoriteGamesTableData,
        BaseReferences<
          _$AppDatabase,
          $FavoriteGamesTableTable,
          FavoriteGamesTableData
        >,
      ),
      FavoriteGamesTableData,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableTableCreateCompanionBuilder =
    AppSettingsTableCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableTableUpdateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTableTable,
          AppSettingsTableData,
          $$AppSettingsTableTableFilterComposer,
          $$AppSettingsTableTableOrderingComposer,
          $$AppSettingsTableTableAnnotationComposer,
          $$AppSettingsTableTableCreateCompanionBuilder,
          $$AppSettingsTableTableUpdateCompanionBuilder,
          (
            AppSettingsTableData,
            BaseReferences<
              _$AppDatabase,
              $AppSettingsTableTable,
              AppSettingsTableData
            >,
          ),
          AppSettingsTableData,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableTableManager(
    _$AppDatabase db,
    $AppSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsTableCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsTableCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTableTable, AppSettingsTableData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $AppSettingsTableTable,
                    AppSettingsTableData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTableTable,
      AppSettingsTableData,
      $$AppSettingsTableTableFilterComposer,
      $$AppSettingsTableTableOrderingComposer,
      $$AppSettingsTableTableAnnotationComposer,
      $$AppSettingsTableTableCreateCompanionBuilder,
      $$AppSettingsTableTableUpdateCompanionBuilder,
      (
        AppSettingsTableData,
        BaseReferences<
          _$AppDatabase,
          $AppSettingsTableTable,
          AppSettingsTableData
        >,
      ),
      AppSettingsTableData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DrawsTableTableTableManager get drawsTable =>
      $$DrawsTableTableTableManager(_db, _db.drawsTable);
  $$TicketsTableTableTableManager get ticketsTable =>
      $$TicketsTableTableTableManager(_db, _db.ticketsTable);
  $$TicketGamesTableTableTableManager get ticketGamesTable =>
      $$TicketGamesTableTableTableManager(_db, _db.ticketGamesTable);
  $$FavoriteGamesTableTableTableManager get favoriteGamesTable =>
      $$FavoriteGamesTableTableTableManager(_db, _db.favoriteGamesTable);
  $$AppSettingsTableTableTableManager get appSettingsTable =>
      $$AppSettingsTableTableTableManager(_db, _db.appSettingsTable);
}
