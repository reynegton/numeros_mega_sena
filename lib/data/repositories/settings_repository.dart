import '../../domain/models/lottery_game_type.dart';
import '../database/app_database.dart';

/// Repositório responsável pela persistência de configurações chave-valor no SQLite.
class SettingsRepository {
  SettingsRepository(this._db);

  static const String simpleBetPriceKey = 'simple_bet_price';
  static const String activeLotteryKey = 'active_lottery_type';
  static const String themeModeKey = 'theme_mode';
  static const String defaultThemeMode = 'system';
  static const Set<String> allowedThemeModes = {'system', 'light', 'dark'};

  final AppDatabase _db;

  /// Retorna a chave de armazenamento do preço da aposta simples para [gameType].
  ///
  /// Para [LotteryGameType.megaSena] mantém `'simple_bet_price'` para
  /// compatibilidade imediata com configurações legadas.
  static String simpleBetPriceKeyFor(LotteryGameType gameType) {
    if (gameType == LotteryGameType.megaSena) {
      return simpleBetPriceKey;
    }
    return 'simple_bet_price_${gameType.apiSlug}';
  }

  /// Observa a modalidade de loteria ativa.
  Stream<LotteryGameType> watchActiveLottery() {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(activeLotteryKey));

    return query.watchSingleOrNull().map(
      (row) => _parseActiveLottery(row?.value),
    );
  }

  /// Retorna a modalidade de loteria ativa.
  Future<LotteryGameType> getActiveLottery() async {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(activeLotteryKey));

    final row = await query.getSingleOrNull();
    return _parseActiveLottery(row?.value);
  }

  /// Define a modalidade de loteria ativa.
  Future<void> setActiveLottery(LotteryGameType gameType) async {
    await _upsertSetting(activeLotteryKey, gameType.apiSlug);
  }

  /// Observa o preço configurado para a aposta simples de [gameType].
  Stream<double> watchSimpleBetPriceFor(LotteryGameType gameType) {
    final key = simpleBetPriceKeyFor(gameType);
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(key));

    return query.watchSingleOrNull().map(
      (row) => _parseSimpleBetPrice(row?.value, gameType: gameType),
    );
  }

  /// Retorna o preço configurado para a aposta simples de [gameType].
  Future<double> getSimpleBetPriceFor(LotteryGameType gameType) async {
    final key = simpleBetPriceKeyFor(gameType);
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(key));

    final row = await query.getSingleOrNull();
    return _parseSimpleBetPrice(row?.value, gameType: gameType);
  }

  /// Define o preço da aposta simples de [gameType]. Deve ser >= 0 e finito.
  Future<void> setSimpleBetPriceFor(
    LotteryGameType gameType,
    double price,
  ) async {
    if (price.isNaN || !price.isFinite || price < 0) {
      throw ArgumentError.value(
        price,
        'price',
        'O preço da aposta simples deve ser um número finito maior ou igual a 0.',
      );
    }

    await _upsertSetting(simpleBetPriceKeyFor(gameType), price.toString());
  }

  /// Remove personalizações de preço de todas as modalidades, restaurando os padrões.
  Future<void> resetAllSimpleBetPrices() async {
    final keys = [
      for (final gameType in LotteryGameType.values)
        simpleBetPriceKeyFor(gameType),
    ];
    await (_db.delete(_db.appSettingsTable)
          ..where((s) => s.key.isIn(keys)))
        .go();
  }

  /// Observa os preços configurados da aposta simples de todas as modalidades.
  Stream<Map<LotteryGameType, double>> watchAllSimpleBetPrices() {
    final keys = [
      for (final gameType in LotteryGameType.values)
        simpleBetPriceKeyFor(gameType),
    ];
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.isIn(keys));

    return query.watch().map(_buildSimpleBetPriceMap);
  }

  /// Retorna os preços configurados da aposta simples de todas as modalidades.
  Future<Map<LotteryGameType, double>> getAllSimpleBetPrices() async {
    final keys = [
      for (final gameType in LotteryGameType.values)
        simpleBetPriceKeyFor(gameType),
    ];
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.isIn(keys));

    final rows = await query.get();
    return _buildSimpleBetPriceMap(rows);
  }

  /// Observa o preço configurado para a aposta simples de 6 dezenas (Mega-Sena).
  Stream<double> watchSimpleBetPrice() =>
      watchSimpleBetPriceFor(LotteryGameType.megaSena);

  /// Retorna o preço configurado para a aposta simples de 6 dezenas (Mega-Sena).
  Future<double> getSimpleBetPrice() =>
      getSimpleBetPriceFor(LotteryGameType.megaSena);

  /// Define o preço da aposta simples de 6 dezenas (Mega-Sena). Deve ser >= 0 e finito.
  Future<void> setSimpleBetPrice(double price) =>
      setSimpleBetPriceFor(LotteryGameType.megaSena, price);

  /// Observa o modo de tema configurado (`'system'`, `'light'` ou `'dark'`).
  Stream<String> watchThemeMode() {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(themeModeKey));

    return query.watchSingleOrNull().map((row) => _parseThemeMode(row?.value));
  }

  /// Retorna o modo de tema configurado (`'system'`, `'light'` ou `'dark'`).
  Future<String> getThemeMode() async {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(themeModeKey));

    final row = await query.getSingleOrNull();
    return _parseThemeMode(row?.value);
  }

  /// Define o modo de tema (`'system'`, `'light'` ou `'dark'`).
  Future<void> setThemeMode(String mode) async {
    if (!allowedThemeModes.contains(mode)) {
      throw ArgumentError.value(
        mode,
        'mode',
        'Modo de tema inválido. Use system, light ou dark.',
      );
    }

    await _upsertSetting(themeModeKey, mode);
  }

  /// Retorna todas as configurações persistidas como mapa chave-valor.
  Future<Map<String, String>> getAllSettings() async {
    final rows = await _db.select(_db.appSettingsTable).get();
    return {for (final row in rows) row.key: row.value};
  }

  /// Restaura todas as configurações em uma única transação, substituindo as atuais.
  Future<void> restoreSettings(Map<String, String> settings) async {
    await _db.transaction(() async {
      await _db.delete(_db.appSettingsTable).go();
      await _db.batch((batch) {
        for (final entry in settings.entries) {
          batch.insert(
            _db.appSettingsTable,
            AppSettingsTableCompanion.insert(
              key: entry.key,
              value: entry.value,
            ),
          );
        }
      });
    });
  }

  Future<void> _upsertSetting(String key, String value) {
    return _db.into(_db.appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion.insert(key: key, value: value),
    );
  }

  LotteryGameType _parseActiveLottery(String? rawValue) {
    return LotteryGameType.tryFromSlug(rawValue) ?? LotteryGameType.megaSena;
  }

  Map<LotteryGameType, double> _buildSimpleBetPriceMap(
    List<AppSettingsTableData> rows,
  ) {
    final byKey = {for (final row in rows) row.key: row.value};
    return Map<LotteryGameType, double>.unmodifiable({
      for (final gameType in LotteryGameType.values)
        gameType: _parseSimpleBetPrice(
          byKey[simpleBetPriceKeyFor(gameType)],
          gameType: gameType,
        ),
    });
  }

  double _parseSimpleBetPrice(
    String? rawValue, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    final defaultPrice = gameType.spec.defaultSimpleBetPrice;
    if (rawValue == null) return defaultPrice;
    final parsed = double.tryParse(rawValue);
    if (parsed == null || parsed.isNaN || !parsed.isFinite || parsed < 0) {
      return defaultPrice;
    }
    return parsed;
  }

  String _parseThemeMode(String? rawValue) {
    if (rawValue == null || !allowedThemeModes.contains(rawValue)) {
      return defaultThemeMode;
    }
    return rawValue;
  }
}
