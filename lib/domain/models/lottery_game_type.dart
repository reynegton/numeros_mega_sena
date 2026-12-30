/// Modalidades de loteria suportadas pela plataforma.
enum LotteryGameType {
  megaSena,
  lotofacil,
  quina,
  lotomania,
  duplaSena;

  /// Identificador usado nas APIs públicas e persistência.
  String get apiSlug => switch (this) {
    LotteryGameType.megaSena => 'megasena',
    LotteryGameType.lotofacil => 'lotofacil',
    LotteryGameType.quina => 'quina',
    LotteryGameType.lotomania => 'lotomania',
    LotteryGameType.duplaSena => 'duplasena',
  };

  /// Especificação oficial de regras, faixas e apresentação da modalidade.
  LotterySpec get spec => switch (this) {
    LotteryGameType.megaSena => _megaSenaSpec,
    LotteryGameType.lotofacil => _lotofacilSpec,
    LotteryGameType.quina => _quinaSpec,
    LotteryGameType.lotomania => _lotomaniaSpec,
    LotteryGameType.duplaSena => _duplaSenaSpec,
  };

  /// Tenta converter uma string (slug, nome ou variação comum) em [LotteryGameType].
  /// Retorna `null` se [raw] for nulo, vazio ou desconhecido.
  static LotteryGameType? tryFromSlug(String? raw) {
    if (raw == null) return null;
    final normalized = raw
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll(RegExp(r'[-_\s]'), '');
    if (normalized.isEmpty) return null;

    return switch (normalized) {
      'megasena' => LotteryGameType.megaSena,
      'lotofacil' => LotteryGameType.lotofacil,
      'quina' => LotteryGameType.quina,
      'lotomania' => LotteryGameType.lotomania,
      'duplasena' => LotteryGameType.duplaSena,
      _ => null,
    };
  }

  /// Converte [raw] em [LotteryGameType], lançando [ArgumentError] caso seja inválido.
  static LotteryGameType fromSlug(String raw) {
    final parsed = tryFromSlug(raw);
    if (parsed == null) {
      throw ArgumentError.value(
        raw,
        'raw',
        'Modalidade de loteria desconhecida: "$raw".',
      );
    }
    return parsed;
  }
}

/// Especificação imutável de uma faixa de premiação de uma modalidade.
class PrizeTierSpec {
  const PrizeTierSpec({
    required this.tier,
    required this.hitCount,
    required this.label,
    required this.canAccumulate,
  });

  /// Ordem da faixa (1 = faixa principal).
  final int tier;

  /// Quantidade de acertos exigida para esta faixa (ex.: 0 na Lotomania).
  final int hitCount;

  /// Nome oficial da faixa (ex.: `'Sena'`, `'15 acertos'`, `'0 acertos'`).
  final String label;

  /// Indica se esta faixa acumula quando não há ganhadores (normalmente tier 1).
  final bool canAccumulate;
}

/// Especificação oficial imutável das regras de uma modalidade de loteria.
class LotterySpec {
  const LotterySpec({
    required this.gameType,
    required this.displayName,
    required this.shortName,
    required this.minBall,
    required this.maxBall,
    required this.drawnCount,
    required this.minBetNumbers,
    required this.maxBetNumbers,
    required this.hasSecondaryDraw,
    required this.defaultSimpleBetPrice,
    required this.teimosinhaPresets,
    required this.gridColumnsDesktop,
    required this.gridColumnsMobile,
    required this.prizeTiers,
    required this.supportsCompactHistory,
  });

  final LotteryGameType gameType;
  final String displayName;
  final String shortName;
  final int minBall;
  final int maxBall;
  final int drawnCount;
  final int minBetNumbers;
  final int maxBetNumbers;
  final bool hasSecondaryDraw;
  final double defaultSimpleBetPrice;
  final List<int> teimosinhaPresets;
  final int gridColumnsDesktop;
  final int gridColumnsMobile;
  final List<PrizeTierSpec> prizeTiers;
  final bool supportsCompactHistory;

  /// Indica se [number] pertence ao volante desta modalidade ([minBall]..[maxBall]).
  bool isValidBall(int number) => number >= minBall && number <= maxBall;

  /// Indica se [count] é uma quantidade válida de dezenas apostadas ([minBetNumbers]..[maxBetNumbers]).
  bool isValidBetSize(int count) =>
      count >= minBetNumbers && count <= maxBetNumbers;
}

const _megaSenaSpec = LotterySpec(
  gameType: LotteryGameType.megaSena,
  displayName: 'Mega-Sena',
  shortName: 'Mega',
  minBall: 1,
  maxBall: 60,
  drawnCount: 6,
  minBetNumbers: 6,
  maxBetNumbers: 20,
  hasSecondaryDraw: false,
  defaultSimpleBetPrice: 6.0,
  teimosinhaPresets: [2, 3, 4, 6, 8, 9, 12],
  gridColumnsDesktop: 10,
  gridColumnsMobile: 6,
  prizeTiers: [
    PrizeTierSpec(tier: 1, hitCount: 6, label: 'Sena', canAccumulate: true),
    PrizeTierSpec(tier: 2, hitCount: 5, label: 'Quina', canAccumulate: false),
    PrizeTierSpec(tier: 3, hitCount: 4, label: 'Quadra', canAccumulate: false),
  ],
  supportsCompactHistory: true,
);

const _lotofacilSpec = LotterySpec(
  gameType: LotteryGameType.lotofacil,
  displayName: 'Lotofácil',
  shortName: 'Lotofácil',
  minBall: 1,
  maxBall: 25,
  drawnCount: 15,
  minBetNumbers: 15,
  maxBetNumbers: 20,
  hasSecondaryDraw: false,
  defaultSimpleBetPrice: 3.5,
  teimosinhaPresets: [3, 6, 12, 18, 24],
  gridColumnsDesktop: 5,
  gridColumnsMobile: 5,
  prizeTiers: [
    PrizeTierSpec(
      tier: 1,
      hitCount: 15,
      label: '15 acertos',
      canAccumulate: true,
    ),
    PrizeTierSpec(
      tier: 2,
      hitCount: 14,
      label: '14 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 3,
      hitCount: 13,
      label: '13 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 4,
      hitCount: 12,
      label: '12 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 5,
      hitCount: 11,
      label: '11 acertos',
      canAccumulate: false,
    ),
  ],
  supportsCompactHistory: false,
);

const _quinaSpec = LotterySpec(
  gameType: LotteryGameType.quina,
  displayName: 'Quina',
  shortName: 'Quina',
  minBall: 1,
  maxBall: 80,
  drawnCount: 5,
  minBetNumbers: 5,
  maxBetNumbers: 15,
  hasSecondaryDraw: false,
  defaultSimpleBetPrice: 3.0,
  teimosinhaPresets: [3, 6, 12, 18, 24],
  gridColumnsDesktop: 10,
  gridColumnsMobile: 8,
  prizeTiers: [
    PrizeTierSpec(tier: 1, hitCount: 5, label: 'Quina', canAccumulate: true),
    PrizeTierSpec(tier: 2, hitCount: 4, label: 'Quadra', canAccumulate: false),
    PrizeTierSpec(tier: 3, hitCount: 3, label: 'Terno', canAccumulate: false),
    PrizeTierSpec(tier: 4, hitCount: 2, label: 'Duque', canAccumulate: false),
  ],
  supportsCompactHistory: false,
);

const _lotomaniaSpec = LotterySpec(
  gameType: LotteryGameType.lotomania,
  displayName: 'Lotomania',
  shortName: 'Lotomania',
  minBall: 0,
  maxBall: 99,
  drawnCount: 20,
  minBetNumbers: 50,
  maxBetNumbers: 50,
  hasSecondaryDraw: false,
  defaultSimpleBetPrice: 3.0,
  teimosinhaPresets: [2, 4, 8],
  gridColumnsDesktop: 10,
  gridColumnsMobile: 6,
  prizeTiers: [
    PrizeTierSpec(
      tier: 1,
      hitCount: 20,
      label: '20 acertos',
      canAccumulate: true,
    ),
    PrizeTierSpec(
      tier: 2,
      hitCount: 19,
      label: '19 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 3,
      hitCount: 18,
      label: '18 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 4,
      hitCount: 17,
      label: '17 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 5,
      hitCount: 16,
      label: '16 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 6,
      hitCount: 15,
      label: '15 acertos',
      canAccumulate: false,
    ),
    PrizeTierSpec(
      tier: 7,
      hitCount: 0,
      label: '0 acertos',
      canAccumulate: false,
    ),
  ],
  supportsCompactHistory: false,
);

const _duplaSenaSpec = LotterySpec(
  gameType: LotteryGameType.duplaSena,
  displayName: 'Dupla Sena',
  shortName: 'Dupla',
  minBall: 1,
  maxBall: 50,
  drawnCount: 6,
  minBetNumbers: 6,
  maxBetNumbers: 15,
  hasSecondaryDraw: true,
  defaultSimpleBetPrice: 3.0,
  teimosinhaPresets: [2, 4, 8, 12],
  gridColumnsDesktop: 10,
  gridColumnsMobile: 5,
  prizeTiers: [
    PrizeTierSpec(tier: 1, hitCount: 6, label: 'Sena', canAccumulate: true),
    PrizeTierSpec(tier: 2, hitCount: 5, label: 'Quina', canAccumulate: false),
    PrizeTierSpec(tier: 3, hitCount: 4, label: 'Quadra', canAccumulate: false),
    PrizeTierSpec(tier: 4, hitCount: 3, label: 'Terno', canAccumulate: false),
  ],
  supportsCompactHistory: false,
);
