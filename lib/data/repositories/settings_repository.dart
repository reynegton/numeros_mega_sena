import '../../domain/use_cases/prize_calculator.dart';
import '../database/app_database.dart';

/// Repositório responsável pela persistência de configurações chave-valor no SQLite.
class SettingsRepository {
  SettingsRepository(this._db);

  static const String simpleBetPriceKey = 'simple_bet_price';
  static const String themeModeKey = 'theme_mode';
  static const String defaultThemeMode = 'system';
  static const Set<String> allowedThemeModes = {'system', 'light', 'dark'};

  final AppDatabase _db;

  /// Observa o preço configurado para a aposta simples de 6 dezenas.
  Stream<double> watchSimpleBetPrice() {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(simpleBetPriceKey));

    return query.watchSingleOrNull().map((row) => _parseSimpleBetPrice(row?.value));
  }

  /// Retorna o preço configurado para a aposta simples de 6 dezenas.
  Future<double> getSimpleBetPrice() async {
    final query = _db.select(_db.appSettingsTable)
      ..where((s) => s.key.equals(simpleBetPriceKey));

    final row = await query.getSingleOrNull();
    return _parseSimpleBetPrice(row?.value);
  }

  /// Define o preço da aposta simples de 6 dezenas. Deve ser >= 0 e finito.
  Future<void> setSimpleBetPrice(double price) async {
    if (price.isNaN || !price.isFinite || price < 0) {
      throw ArgumentError.value(
        price,
        'price',
        'O preço da aposta simples deve ser um número finito maior ou igual a 0.',
      );
    }

    await _upsertSetting(simpleBetPriceKey, price.toString());
  }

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

  double _parseSimpleBetPrice(String? rawValue) {
    if (rawValue == null) return PrizeCalculator.defaultSimpleBetPrice;
    final parsed = double.tryParse(rawValue);
    if (parsed == null || parsed.isNaN || !parsed.isFinite || parsed < 0) {
      return PrizeCalculator.defaultSimpleBetPrice;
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
