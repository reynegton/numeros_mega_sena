import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/settings_repository.dart';
import '../../../domain/models/lottery_game_type.dart';

/// Controlador global da modalidade de loteria ativa nas telas do aplicativo.
class ActiveLotteryController extends ChangeNotifier {
  ActiveLotteryController({required this._settingsRepository}) {
    _subscription = _settingsRepository.watchActiveLottery().listen(
      (gameType) {
        if (_pendingUpdates > 0) return;
        _persistedGameType = gameType;
        if (_activeGameType == gameType) return;
        _activeGameType = gameType;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao observar modalidade ativa: $error';
        _safeNotify();
      },
    );
  }

  final SettingsRepository _settingsRepository;

  StreamSubscription<LotteryGameType>? _subscription;

  LotteryGameType _persistedGameType = LotteryGameType.megaSena;
  LotteryGameType _activeGameType = LotteryGameType.megaSena;
  String? _errorMessage;
  int _pendingUpdates = 0;
  int _requestSequence = 0;
  bool _disposed = false;

  /// Modalidade de loteria atualmente ativa.
  LotteryGameType get activeGameType => _activeGameType;

  /// Última mensagem de erro ao observar ou persistir a modalidade ativa.
  String? get errorMessage => _errorMessage;

  /// Atualiza a modalidade ativa de forma otimista e persiste nas configurações.
  ///
  /// Em caso de falha na persistência, restaura a última modalidade persistida
  /// em [_persistedGameType] e registra a mensagem em [errorMessage].
  Future<void> setActiveLottery(LotteryGameType gameType) async {
    if (_activeGameType == gameType && _errorMessage == null) {
      return;
    }

    final requestId = ++_requestSequence;

    _activeGameType = gameType;
    _errorMessage = null;
    _pendingUpdates++;
    _safeNotify();

    try {
      await _settingsRepository.setActiveLottery(gameType);
      _persistedGameType = gameType;
    } catch (error) {
      if (requestId == _requestSequence) {
        _activeGameType = _persistedGameType;
        _errorMessage = 'Erro ao salvar modalidade ativa: $error';
        _safeNotify();
      }
    } finally {
      if (_pendingUpdates > 0) {
        _pendingUpdates--;
      }
    }
  }

  /// Limpa a mensagem de erro atual.
  void clearError() {
    if (_errorMessage == null) return;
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
    _subscription?.cancel();
    super.dispose();
  }
}
