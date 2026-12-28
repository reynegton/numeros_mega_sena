import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/use_cases/historical_check_use_case.dart';

/// ViewModel responsável pela conferência histórica offline de jogos (6..20 dezenas).
class HistoryCheckViewModel extends ChangeNotifier {
  HistoryCheckViewModel({
    required this._drawRepository,
    required this._favoriteGameRepository,
    HistoricalCheckUseCase? historicalCheckUseCase,
  }) : _historicalCheckUseCase =
           historicalCheckUseCase ?? const HistoricalCheckUseCase() {
    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        _draws = draws;
        _historyCount = draws.length;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar histórico local: $error';
        _safeNotify();
      },
    );

    _favoritesSubscription = _favoriteGameRepository.watchAllFavorites().listen(
      (favorites) {
        _favorites = List.unmodifiable(favorites);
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

  List<DrawResult> _draws = const [];
  int _historyCount = 0;
  List<FavoriteGame> _favorites = const [];
  Set<int> _selectedNumbers = const {};
  HistoricalCheckReport? _report;
  bool _isSyncingHistory = false;
  int? _loadingContestNumber;
  String? _statusMessage;
  String? _errorMessage;
  bool _disposed = false;

  int get historyCount => _historyCount;
  List<FavoriteGame> get favorites => _favorites;
  Set<int> get selectedNumbers => _selectedNumbers;
  HistoricalCheckReport? get report => _report;
  bool get isSyncingHistory => _isSyncingHistory;
  int? get loadingContestNumber => _loadingContestNumber;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;

  bool get canCheck =>
      _selectedNumbers.length >= 6 && _selectedNumbers.length <= 20;

  void setSelectedNumbers(List<int> numbers) {
    final normalized = <int>{};
    for (final number in numbers) {
      if (number >= 1 && number <= 60) {
        normalized.add(number);
        if (normalized.length == 20) break;
      }
    }
    final sorted = normalized.toList()..sort();
    _selectedNumbers = Set.unmodifiable(sorted);
    _errorMessage = null;
    _safeNotify();
  }

  void loadFavorite(FavoriteGame favorite) {
    _selectedNumbers = Set.unmodifiable(favorite.numbers);
    _errorMessage = null;
    _statusMessage = 'Favorito "${favorite.name}" carregado.';
    _safeNotify();
  }

  Future<void> runCheck() async {
    if (!canCheck) {
      _errorMessage = 'Selecione entre 6 e 20 dezenas para conferir.';
      _statusMessage = null;
      _safeNotify();
      return;
    }

    _errorMessage = null;
    if (_draws.isEmpty) {
      _draws = await _drawRepository.getAllDraws();
      _historyCount = _draws.length;
    }

    final sortedBet = _selectedNumbers.toList()..sort();
    _report = _historicalCheckUseCase.checkAgainstHistory(
      betNumbers: sortedBet,
      history: _draws,
    );

    final totalWins = _report!.winningMatches.length;
    _statusMessage = totalWins == 0
        ? 'Conferência concluída: nenhum prêmio encontrado nos ${_report!.totalDrawsChecked} concursos.'
        : 'Conferência concluída: $totalWins concurso(s) premiado(s) encontrado(s).';
    _safeNotify();
  }

  Future<void> syncFullHistory() async {
    if (_isSyncingHistory) return;

    _isSyncingHistory = true;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      final inserted = await _drawRepository.syncFullCompactHistory();
      _draws = await _drawRepository.getAllDraws();
      _historyCount = _draws.length;
      _statusMessage = inserted == 0
          ? 'Histórico já estava atualizado ($_historyCount concursos).'
          : '$inserted novo(s) concurso(s) adicionado(s) ao cache local.';
    } catch (error) {
      _errorMessage = 'Falha ao sincronizar histórico completo: $error';
    } finally {
      _isSyncingHistory = false;
      _safeNotify();
    }
  }

  Future<void> fetchContestPrizeDetails(int contestNumber) async {
    if (_loadingContestNumber != null) return;

    _loadingContestNumber = contestNumber;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      await _drawRepository.syncContest(contestNumber);
      _draws = await _drawRepository.getAllDraws();
      _historyCount = _draws.length;

      if (canCheck) {
        final sortedBet = _selectedNumbers.toList()..sort();
        _report = _historicalCheckUseCase.checkAgainstHistory(
          betNumbers: sortedBet,
          history: _draws,
        );
      }

      _statusMessage = 'Rateio do concurso $contestNumber atualizado.';
    } catch (error) {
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
