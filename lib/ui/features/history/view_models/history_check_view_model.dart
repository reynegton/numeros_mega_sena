import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/use_cases/historical_check_use_case.dart';

/// ViewModel responsável pela conferência histórica offline de jogos por modalidade.
class HistoryCheckViewModel extends ChangeNotifier {
  HistoryCheckViewModel({
    required this._drawRepository,
    required this._favoriteGameRepository,
    HistoricalCheckUseCase? historicalCheckUseCase,
    LotteryGameType initialGameType = LotteryGameType.megaSena,
  }) : _historicalCheckUseCase =
           historicalCheckUseCase ?? const HistoricalCheckUseCase(),
       _selectedGameType = initialGameType {
    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        _allDraws = List.unmodifiable(draws);
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar histórico local: $error';
        _safeNotify();
      },
    );

    _favoritesSubscription = _favoriteGameRepository.watchAllFavorites().listen(
      (favorites) {
        _allFavorites = List.unmodifiable(favorites);
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar favoritos: $error';
        _safeNotify();
      },
    );
  }

  final DrawRepository _drawRepository;
  final FavoriteGameRepository _favoriteGameRepository;
  final HistoricalCheckUseCase _historicalCheckUseCase;

  StreamSubscription<List<DrawResult>>? _drawsSubscription;
  StreamSubscription<List<FavoriteGame>>? _favoritesSubscription;

  LotteryGameType _selectedGameType;
  List<DrawResult> _allDraws = const [];
  List<FavoriteGame> _allFavorites = const [];
  Set<int> _selectedNumbers = const {};
  HistoricalCheckReport? _report;
  bool _isSyncingHistory = false;
  int? _loadingContestNumber;
  String? _statusMessage;
  String? _errorMessage;
  bool _disposed = false;

  LotteryGameType get selectedGameType => _selectedGameType;

  bool get supportsCompactHistory =>
      _selectedGameType.spec.supportsCompactHistory;

  List<DrawResult> get _drawsForSelectedType => _allDraws
      .where((draw) => draw.gameType == _selectedGameType)
      .toList(growable: false);

  int get historyCount =>
      _allDraws.where((draw) => draw.gameType == _selectedGameType).length;

  List<FavoriteGame> get favorites => List.unmodifiable(
    _allFavorites.where((fav) => fav.gameType == _selectedGameType),
  );

  Set<int> get selectedNumbers => _selectedNumbers;
  HistoricalCheckReport? get report => _report;
  bool get isSyncingHistory => _isSyncingHistory;
  int? get loadingContestNumber => _loadingContestNumber;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  bool get canCheck =>
      _selectedGameType.spec.isValidBetSize(_selectedNumbers.length);

  void setSelectedGameType(LotteryGameType gameType) {
    if (_selectedGameType == gameType) return;
    _selectedGameType = gameType;
    _selectedNumbers = const {};
    _report = null;
    _statusMessage = null;
    _errorMessage = null;
    _safeNotify();
  }

  void setSelectedNumbers(List<int> numbers) {
    final spec = _selectedGameType.spec;
    final normalized = <int>{};
    for (final number in numbers) {
      if (spec.isValidBall(number)) {
        normalized.add(number);
        if (normalized.length == spec.maxBetNumbers) break;
      }
    }
    final sorted = normalized.toList()..sort();
    _selectedNumbers = Set.unmodifiable(sorted);
    _errorMessage = null;
    _safeNotify();
  }

  void loadFavorite(FavoriteGame favorite) {
    if (_selectedGameType != favorite.gameType) {
      _selectedGameType = favorite.gameType;
      _report = null;
    }
    _selectedNumbers = Set.unmodifiable(favorite.numbers);
    _errorMessage = null;
    _statusMessage = 'Favorito "${favorite.name}" carregado.';
    _safeNotify();
  }

  Future<void> runCheck() async {
    final gameType = _selectedGameType;
    if (!canCheck) {
      final spec = gameType.spec;
      final rangeText = spec.minBetNumbers == spec.maxBetNumbers
          ? 'exatamente ${spec.minBetNumbers}'
          : 'entre ${spec.minBetNumbers} e ${spec.maxBetNumbers}';
      _errorMessage = 'Selecione $rangeText dezenas para conferir.';
      _statusMessage = null;
      _safeNotify();
      return;
    }

    final sortedBet = _selectedNumbers.toList()..sort();
    _errorMessage = null;
    if (_allDraws.isEmpty) {
      final loadedDraws = List<DrawResult>.unmodifiable(
        await _drawRepository.getAllDraws(),
      );
      if (_disposed) return;
      _allDraws = loadedDraws;
      if (_selectedGameType != gameType) return;
    }

    final historyForType = _allDraws
        .where((draw) => draw.gameType == gameType)
        .toList(growable: false);

    _report = _historicalCheckUseCase.checkAgainstHistory(
      betNumbers: sortedBet,
      history: historyForType,
      gameType: gameType,
    );

    final totalWins = _report!.winningMatches.length;
    _statusMessage = totalWins == 0
        ? 'Conferência concluída: nenhum prêmio encontrado nos ${_report!.totalDrawsChecked} concursos.'
        : 'Conferência concluída: $totalWins concurso(s) premiado(s) encontrado(s).';
    _safeNotify();
  }

  Future<void> syncFullHistory() async {
    if (_isSyncingHistory) return;

    final gameType = _selectedGameType;
    if (!gameType.spec.supportsCompactHistory) {
      _errorMessage = null;
      _statusMessage =
          'Histórico compacto automático ainda não está disponível para ${gameType.spec.displayName}.';
      _safeNotify();
      return;
    }

    _isSyncingHistory = true;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      final inserted = await _drawRepository.syncFullCompactHistory(
        gameType: gameType,
      );
      final loadedDraws = List<DrawResult>.unmodifiable(
        await _drawRepository.getAllDraws(),
      );
      if (_disposed) return;
      _allDraws = loadedDraws;
      if (_selectedGameType != gameType) return;
      _statusMessage = inserted == 0
          ? 'Histórico já estava atualizado ($historyCount concursos).'
          : '$inserted novo(s) concurso(s) adicionado(s) ao cache local.';
    } catch (error) {
      if (_disposed || _selectedGameType != gameType) return;
      _errorMessage = 'Falha ao sincronizar histórico completo: $error';
    } finally {
      _isSyncingHistory = false;
      _safeNotify();
    }
  }

  Future<void> fetchContestPrizeDetails(int contestNumber) async {
    if (_loadingContestNumber != null) return;

    final gameType = _selectedGameType;
    final canRecompute = gameType.spec.isValidBetSize(_selectedNumbers.length);
    final sortedBet = canRecompute ? (_selectedNumbers.toList()..sort()) : null;

    _loadingContestNumber = contestNumber;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      await _drawRepository.syncContest(
        contestNumber,
        gameType: gameType,
      );
      final loadedDraws = List<DrawResult>.unmodifiable(
        await _drawRepository.getAllDraws(),
      );
      if (_disposed) return;
      _allDraws = loadedDraws;
      if (_selectedGameType != gameType) return;

      if (sortedBet != null) {
        _report = _historicalCheckUseCase.checkAgainstHistory(
          betNumbers: sortedBet,
          history: _drawsForSelectedType,
          gameType: gameType,
        );
      }

      _statusMessage = 'Rateio do concurso $contestNumber atualizado.';
    } catch (error) {
      if (_disposed || _selectedGameType != gameType) return;
      _errorMessage =
          'Falha ao consultar rateio do concurso $contestNumber: $error';
    } finally {
      _loadingContestNumber = null;
      _safeNotify();
    }
  }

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
    _drawsSubscription?.cancel();
    _favoritesSubscription?.cancel();
    super.dispose();
  }
}
