import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../core/formatters/brl_formatter.dart';

/// ViewModel responsável por listar, filtrar, sincronizar e gerenciar sorteios manuais.
class DrawsViewModel extends ChangeNotifier {
  DrawsViewModel({required this._drawRepository}) {
    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (items) {
        _draws = items;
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
  List<DrawResult> _draws = const [];
  String _searchQuery = '';
  bool _isBusy = false;
  String? _statusMessage;
  String? _errorMessage;
  SyncDrawOutcome? _lastSyncOutcome;

  List<DrawResult> get draws => _draws;
  String get searchQuery => _searchQuery;
  bool get isBusy => _isBusy;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  SyncDrawOutcome? get lastSyncOutcome => _lastSyncOutcome;

  /// Número de concurso sugerido para cadastro manual (`último + 1`).
  int get suggestedNextContest =>
      _draws.isEmpty ? 1 : _draws.first.contestNumber + 1;

  /// Lista de sorteios filtrada por número do concurso ou data (`dd/MM/yyyy`).
  List<DrawResult> get filteredDraws {
    final trimmed = _searchQuery.trim().toLowerCase();
    if (trimmed.isEmpty) return _draws;

    return _draws.where((draw) {
      final contestMatches = draw.contestNumber.toString().contains(trimmed);
      final dateText = BrlFormatter.formatDate(draw.drawDate).toLowerCase();
      final dateMatches = dateText != '-' && dateText.contains(trimmed);
      return contestMatches || dateMatches;
    }).toList(growable: false);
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

  /// Sincroniza o último resultado oficial da API.
  Future<SyncDrawOutcome?> syncLatest() async {
    return _runBusy(() async {
      final outcome = await _drawRepository.syncLatestDraw();
      _applySyncOutcome(outcome);
      return outcome;
    });
  }

  /// Sincroniza um concurso específico oficial da API.
  Future<SyncDrawOutcome?> syncContest(int contestNumber) async {
    return _runBusy(() async {
      final outcome = await _drawRepository.syncContest(contestNumber);
      _applySyncOutcome(outcome);
      return outcome;
    });
  }

  /// Baixa o histórico compacto completo da API e insere apenas concursos ausentes.
  Future<int?> syncFullHistory() async {
    return _runBusy(() async {
      final addedCount = await _drawRepository.syncFullCompactHistory();
      _statusMessage = addedCount == 0
          ? 'Histórico já está atualizado. Nenhum novo concurso adicionado.'
          : '$addedCount novo(s) concurso(s) adicionado(s) ao histórico local.';
      return addedCount;
    });
  }

  /// Salva um resultado manual provisório.
  Future<void> saveManualDraw(DrawResult draw) async {
    await _runBusy(() async {
      await _drawRepository.saveManualDraw(draw);
      _statusMessage =
          'Concurso #${draw.contestNumber} salvo como Manual / Provisório.';
    });
  }

  /// Remove um concurso manual provisório.
  Future<bool> deleteManualDraw(int contestNumber) async {
    final result = await _runBusy(() async {
      final deleted = await _drawRepository.deleteManualDraw(contestNumber);
      _statusMessage = deleted
          ? 'Concurso manual #$contestNumber excluído.'
          : 'Concurso #$contestNumber não pôde ser excluído.';
      return deleted;
    });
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

  Future<T?> _runBusy<T>(Future<T> Function() action) async {
    _isBusy = true;
    _errorMessage = null;
    _statusMessage = null;
    _lastSyncOutcome = null;
    _notifySafely();

    try {
      return await action();
    } catch (error) {
      _errorMessage = error.toString();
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
