import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../core/formatters/brl_formatter.dart';

/// ViewModel responsável por listar, filtrar, sincronizar e gerenciar sorteios manuais.
class DrawsViewModel extends ChangeNotifier {
  DrawsViewModel({
    required this._drawRepository,
    LotteryGameType initialGameType = LotteryGameType.megaSena,
  }) : _selectedGameType = initialGameType {
    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (items) {
        _allDraws = List.unmodifiable(items);
        _notifySafely();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifySafely();
      },
    );
  }

  final DrawRepository _drawRepository;

  StreamSubscription<List<DrawResult>>? _drawsSubscription;

  bool _disposed = false;
  List<DrawResult> _allDraws = const [];
  LotteryGameType _selectedGameType;
  String _searchQuery = '';
  bool _isBusy = false;
  String? _statusMessage;
  String? _errorMessage;
  SyncDrawOutcome? _lastSyncOutcome;

  /// Modalidade de loteria atualmente selecionada na tela de sorteios.
  LotteryGameType get selectedGameType => _selectedGameType;

  /// Indica se a modalidade selecionada suporta histórico compacto.
  bool get supportsCompactHistory =>
      _selectedGameType.spec.supportsCompactHistory;

  /// Todos os sorteios persistidos em todas as modalidades.
  List<DrawResult> get allDraws => _allDraws;

  /// Sorteios da modalidade selecionada em [selectedGameType].
  List<DrawResult> get draws => List.unmodifiable(
    _allDraws.where((draw) => draw.gameType == _selectedGameType),
  );

  String get searchQuery => _searchQuery;
  bool get isBusy => _isBusy;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  SyncDrawOutcome? get lastSyncOutcome => _lastSyncOutcome;

  /// Número de concurso sugerido para cadastro manual (`último + 1`) da modalidade selecionada.
  int get suggestedNextContest {
    final currentDraws = draws;
    if (currentDraws.isEmpty) return 1;
    var maxContest = currentDraws.first.contestNumber;
    for (final draw in currentDraws) {
      if (draw.contestNumber > maxContest) {
        maxContest = draw.contestNumber;
      }
    }
    return maxContest + 1;
  }

  /// Lista de sorteios da modalidade selecionada filtrada por número do concurso ou data (`dd/MM/yyyy`).
  List<DrawResult> get filteredDraws {
    final currentDraws = draws;
    final trimmed = _searchQuery.trim().toLowerCase();
    if (trimmed.isEmpty) return currentDraws;

    return currentDraws.where((draw) {
      final contestMatches = draw.contestNumber.toString().contains(trimmed);
      final dateText = BrlFormatter.formatDate(draw.drawDate).toLowerCase();
      final dateMatches = dateText != '-' && dateText.contains(trimmed);
      return contestMatches || dateMatches;
    }).toList(growable: false);
  }

  /// Altera a modalidade selecionada, limpa mensagens anteriores e atualiza a listagem exibida.
  void setSelectedGameType(LotteryGameType gameType) {
    if (_selectedGameType == gameType) return;
    _selectedGameType = gameType;
    _statusMessage = null;
    _errorMessage = null;
    _lastSyncOutcome = null;
    _notifySafely();
  }

  /// Atualiza o termo de pesquisa (número do concurso ou data `dd/MM/yyyy`).
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _notifySafely();
  }

  /// Limpa mensagens de feedback e o último alerta de sincronização.
  void clearMessages() {
    _statusMessage = null;
    _errorMessage = null;
    _lastSyncOutcome = null;
    _notifySafely();
  }

  /// Sincroniza o último resultado oficial da API para [selectedGameType].
  Future<SyncDrawOutcome?> syncLatest() async {
    final gameType = _selectedGameType;
    return _runBusy(() async {
      final outcome = await _drawRepository.syncLatestDraw(
        gameType: gameType,
      );
      if (!_disposed && _selectedGameType == gameType) {
        _applySyncOutcome(outcome);
      }
      return outcome;
    }, scopedGameType: gameType);
  }

  /// Sincroniza um concurso específico oficial da API para [selectedGameType].
  Future<SyncDrawOutcome?> syncContest(int contestNumber) async {
    final gameType = _selectedGameType;
    return _runBusy(() async {
      final outcome = await _drawRepository.syncContest(
        contestNumber,
        gameType: gameType,
      );
      if (!_disposed && _selectedGameType == gameType) {
        _applySyncOutcome(outcome);
      }
      return outcome;
    }, scopedGameType: gameType);
  }

  /// Baixa o histórico compacto completo da API para [selectedGameType] e insere apenas concursos ausentes.
  Future<int?> syncFullCompactHistory() async {
    final gameType = _selectedGameType;
    return _runBusy(() async {
      if (!gameType.spec.supportsCompactHistory) {
        if (!_disposed && _selectedGameType == gameType) {
          _statusMessage =
              'Histórico compacto automático ainda não está disponível para ${gameType.spec.displayName}.';
        }
        return 0;
      }
      final addedCount = await _drawRepository.syncFullCompactHistory(
        gameType: gameType,
      );
      if (!_disposed && _selectedGameType == gameType) {
        _statusMessage = addedCount == 0
            ? 'Histórico já está atualizado. Nenhum novo concurso adicionado.'
            : '$addedCount novo(s) concurso(s) adicionado(s) ao histórico local.';
      }
      return addedCount;
    }, scopedGameType: gameType);
  }

  /// Alias legado para [syncFullCompactHistory].
  Future<int?> syncFullHistory() => syncFullCompactHistory();

  /// Salva um resultado manual provisório (respeitando [draw.gameType]).
  Future<void> saveManualDraw(DrawResult draw) async {
    await _runBusy(() async {
      await _drawRepository.saveManualDraw(draw);
      if (!_disposed && _selectedGameType == draw.gameType) {
        _statusMessage =
            'Concurso #${draw.contestNumber} salvo como Manual / Provisório.';
      }
    }, scopedGameType: draw.gameType);
  }

  /// Remove um concurso manual provisório de [selectedGameType].
  Future<bool> deleteManualDraw(int contestNumber) async {
    final gameType = _selectedGameType;
    final result = await _runBusy(() async {
      final deleted = await _drawRepository.deleteManualDraw(
        contestNumber,
        gameType: gameType,
      );
      if (!_disposed && _selectedGameType == gameType) {
        _statusMessage = deleted
            ? 'Concurso manual #$contestNumber excluído.'
            : 'Concurso #$contestNumber não pôde ser excluído.';
      }
      return deleted;
    }, scopedGameType: gameType);
    return result ?? false;
  }

  void _applySyncOutcome(SyncDrawOutcome outcome) {
    _lastSyncOutcome = outcome;
    final contest = outcome.draw.contestNumber;

    if (outcome.replacedManualDraw && (outcome.diff?.hasDivergence ?? false)) {
      _statusMessage =
          'Concurso #$contest oficial substituiu o registro manual com divergência nas dezenas.';
    } else if (outcome.replacedManualDraw) {
      _statusMessage =
          'Concurso #$contest oficial confirmou e substituiu o registro manual.';
    } else {
      _statusMessage = 'Concurso #$contest sincronizado com sucesso.';
    }
  }

  Future<T?> _runBusy<T>(
    Future<T> Function() action, {
    LotteryGameType? scopedGameType,
  }) async {
    if (_isBusy) return null;

    _isBusy = true;
    _errorMessage = null;
    _statusMessage = null;
    _lastSyncOutcome = null;
    _notifySafely();

    try {
      return await action();
    } catch (error) {
      if (!_disposed &&
          (scopedGameType == null || _selectedGameType == scopedGameType)) {
        _errorMessage = error.toString();
      }
      return null;
    } finally {
      _isBusy = false;
      _notifySafely();
    }
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _drawsSubscription?.cancel();
    super.dispose();
  }
}
