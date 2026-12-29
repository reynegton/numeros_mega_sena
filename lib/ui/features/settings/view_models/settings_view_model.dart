import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../data/services/backup_service.dart';
import '../../../../domain/use_cases/prize_calculator.dart';

/// ViewModel responsável pelas preferências do aplicativo e backup/exportação.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._ticketRepository,
    required this._favoriteGameRepository,
    required this._drawRepository,
    required this._settingsRepository,
    BackupService? backupService,
  }) : _backupService = backupService ?? const BackupService() {
    _priceSubscription = _settingsRepository.watchSimpleBetPrice().listen(
      (price) {
        _simpleBetPrice = price;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar valor da aposta: $error';
        _safeNotify();
      },
    );

    _themeSubscription = _settingsRepository.watchThemeMode().listen(
      (mode) {
        _themeMode = mode;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar tema: $error';
        _safeNotify();
      },
    );
  }

  final TicketRepository _ticketRepository;
  final FavoriteGameRepository _favoriteGameRepository;
  final DrawRepository _drawRepository;
  final SettingsRepository _settingsRepository;
  final BackupService _backupService;

  StreamSubscription<double>? _priceSubscription;
  StreamSubscription<String>? _themeSubscription;

  double _simpleBetPrice = PrizeCalculator.defaultSimpleBetPrice;
  String _themeMode = SettingsRepository.defaultThemeMode;
  String? _statusMessage;
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;

  double get simpleBetPrice => _simpleBetPrice;
  String get themeMode => _themeMode;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  /// Atualiza o valor da aposta simples de 6 dezenas.
  Future<void> updateSimpleBetPrice(double price) async {
    if (price.isNaN || !price.isFinite || price < 0) {
      _errorMessage = 'Informe um valor válido maior ou igual a zero.';
      _statusMessage = null;
      _safeNotify();
      return;
    }

    _errorMessage = null;
    _statusMessage = null;
    try {
      await _settingsRepository.setSimpleBetPrice(price);
      _simpleBetPrice = price;
      _statusMessage = 'Valor da aposta simples atualizado.';
    } catch (error) {
      _errorMessage = 'Erro ao atualizar valor da aposta: $error';
    }
    _safeNotify();
  }

  /// Atualiza o modo de tema do aplicativo (`system`, `light` ou `dark`).
  Future<void> updateThemeMode(String mode) async {
    _errorMessage = null;
    _statusMessage = null;
    try {
      await _settingsRepository.setThemeMode(mode);
      _themeMode = mode;
      _statusMessage = 'Tema atualizado.';
    } catch (error) {
      _errorMessage = 'Erro ao atualizar tema: $error';
    }
    _safeNotify();
  }

  /// Gera o JSON completo de backup com bilhetes, favoritos, sorteios manuais e configurações.
  Future<String> buildBackupJson() async {
    final tickets = await _ticketRepository.getAllTickets();
    final favorites = await _favoriteGameRepository.getAllFavorites();
    final allDraws = await _drawRepository.getAllDraws();
    final manualDraws = allDraws
        .where((draw) => draw.isProvisionalManual)
        .toList();
    final settings = await _settingsRepository.getAllSettings();

    return _backupService.exportToJson(
      tickets: tickets,
      favorites: favorites,
      manualDraws: manualDraws,
      settings: settings,
    );
  }

  /// Gera a exportação CSV dos bilhetes cadastrados.
  Future<String> buildTicketsCsv() async {
    final tickets = await _ticketRepository.getAllTickets();
    return _backupService.exportTicketsToCsv(tickets);
  }

  /// Restaura todos os dados a partir de um backup JSON versionado.
  Future<void> restoreFromBackupJson(String jsonContent) async {
    if (_isBusy) return;
    _isBusy = true;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      final snapshot = _backupService.importFromJson(jsonContent);
      await _ticketRepository.replaceAllTickets(snapshot.tickets);
      await _favoriteGameRepository.replaceAllFavorites(snapshot.favorites);
      for (final draw in snapshot.manualDraws) {
        await _drawRepository.saveManualDraw(draw);
      }
      await _settingsRepository.restoreSettings(snapshot.settings);

      _simpleBetPrice = await _settingsRepository.getSimpleBetPrice();
      _themeMode = await _settingsRepository.getThemeMode();

      _statusMessage =
          'Backup restaurado: ${snapshot.tickets.length} bilhete(s), '
          '${snapshot.favorites.length} favorito(s) e '
          '${snapshot.manualDraws.length} sorteio(s) manual(is).';
    } on BackupFormatException catch (error) {
      _errorMessage = error.message;
    } catch (error) {
      _errorMessage = 'Falha ao restaurar backup: $error';
    } finally {
      _isBusy = false;
      _safeNotify();
    }
  }

  /// Define uma mensagem de status e limpa eventual mensagem de erro.
  void setStatusMessage(String? message) {
    _statusMessage = message;
    if (message != null) {
      _errorMessage = null;
    }
    _safeNotify();
  }

  /// Define uma mensagem de erro e limpa eventual mensagem de status.
  void setErrorMessage(String? message) {
    _errorMessage = message;
    if (message != null) {
      _statusMessage = null;
    }
    _safeNotify();
  }

  /// Limpa as mensagens de status e erro.
  void clearMessages() {
    _statusMessage = null;
    _errorMessage = null;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _priceSubscription?.cancel();
    _themeSubscription?.cancel();
    super.dispose();
  }
}
