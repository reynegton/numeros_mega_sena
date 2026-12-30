import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/check_ticket_use_case.dart';

/// Resultado da simulação instantânea ("Modo Ansiedade") sem persistência.
typedef SimulationResult = ({
  List<TicketContestCheckResult> tickets,
  List<GameCheckResult> favorites,
});

/// ViewModel do Dashboard: observa último concurso por modalidade, bilhetes e favoritos,
/// sincroniza com a API e coordena simulação e cadastro manual provisório.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._drawRepository,
    required this._ticketRepository,
    required this._favoriteGameRepository,
    CheckTicketUseCase? checkTicketUseCase,
    this._activeGameType = LotteryGameType.megaSena,
  }) : _checkTicketUseCase = checkTicketUseCase ?? const CheckTicketUseCase() {
    _allDrawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        final latestByType = <LotteryGameType, DrawResult>{};
        for (final draw in draws) {
          final existing = latestByType[draw.gameType];
          if (existing == null || draw.contestNumber > existing.contestNumber) {
            latestByType[draw.gameType] = draw;
          }
        }
        _latestDrawsByGameType = Map.unmodifiable(latestByType);
        _recomputeLatestResults();
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao observar último concurso: $error';
        _safeNotify();
      },
    );

    _ticketsSubscription = _ticketRepository.watchAllTickets().listen(
      (tickets) {
        _tickets = List.unmodifiable(tickets);
        _recomputeLatestResults();
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao observar bilhetes: $error';
        _safeNotify();
      },
    );

    _favoritesSubscription = _favoriteGameRepository.watchAllFavorites().listen(
      (favorites) {
        _favorites = List.unmodifiable(favorites);
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao observar favoritos: $error';
        _safeNotify();
      },
    );
  }

  final DrawRepository _drawRepository;
  final TicketRepository _ticketRepository;
  final FavoriteGameRepository _favoriteGameRepository;
  final CheckTicketUseCase _checkTicketUseCase;

  StreamSubscription<List<DrawResult>>? _allDrawsSubscription;
  StreamSubscription<List<Ticket>>? _ticketsSubscription;
  StreamSubscription<List<FavoriteGame>>? _favoritesSubscription;

  LotteryGameType _activeGameType;
  Map<LotteryGameType, DrawResult> _latestDrawsByGameType = const {};
  List<TicketContestCheckResult> _latestContestResults = const [];
  List<Ticket> _tickets = const [];
  List<FavoriteGame> _favorites = const [];
  bool _isSyncing = false;
  String? _errorMessage;
  SyncDrawOutcome? _lastSyncOutcome;
  bool _disposed = false;

  LotteryGameType get activeGameType => _activeGameType;

  Map<LotteryGameType, DrawResult> get latestDrawsByGameType =>
      _latestDrawsByGameType;

  DrawResult? get latestDraw => _latestDrawsByGameType[_activeGameType];

  DrawResult? latestDrawFor(LotteryGameType gameType) =>
      _latestDrawsByGameType[gameType];

  List<TicketContestCheckResult> get latestContestResults =>
      _latestContestResults;

  List<Ticket> get tickets => _tickets;

  List<FavoriteGame> get favorites => _favorites;

  bool get isSyncing => _isSyncing;

  String? get errorMessage => _errorMessage;

  SyncDrawOutcome? get lastSyncOutcome => _lastSyncOutcome;

  bool get hasDivergenceAlert =>
      _lastSyncOutcome?.replacedManualDraw == true &&
      (_lastSyncOutcome?.diff?.hasDivergence ?? false);

  int get suggestedNextContest => suggestedNextContestFor(_activeGameType);

  int suggestedNextContestFor(LotteryGameType gameType) =>
      (_latestDrawsByGameType[gameType]?.contestNumber ?? 0) + 1;

  /// Atualiza a modalidade ativa exibida como destaque em [latestDraw].
  void setActiveGameType(LotteryGameType gameType) {
    if (_activeGameType == gameType) return;
    _activeGameType = gameType;
    _recomputeLatestResults();
    _safeNotify();
  }

  /// Sincroniza o último resultado oficial da modalidade ativa via API pública.
  Future<void> syncLatest() => syncLatestFor(_activeGameType);

  /// Sincroniza o último resultado oficial de [gameType] via API pública e atualiza o banco.
  Future<void> syncLatestFor(LotteryGameType gameType) async {
    if (_isSyncing) return;

    _isSyncing = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final outcome = await _drawRepository.syncLatestDraw(gameType: gameType);
      _lastSyncOutcome = outcome;
      final current = _latestDrawsByGameType[gameType];
      if (current == null ||
          outcome.draw.contestNumber >= current.contestNumber) {
        _latestDrawsByGameType = Map.unmodifiable({
          ..._latestDrawsByGameType,
          gameType: outcome.draw,
        });
        _recomputeLatestResults();
      }
    } catch (error) {
      _errorMessage = 'Não foi possível sincronizar o último concurso: $error';
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Sincroniza o último resultado oficial de todas as modalidades suportadas.
  Future<void> syncAllLatest() async {
    if (_isSyncing) return;

    _isSyncing = true;
    _errorMessage = null;
    _safeNotify();

    final syncedDraws = <LotteryGameType, DrawResult>{};
    final errors = <String>[];
    SyncDrawOutcome? divergentOutcome;
    SyncDrawOutcome? activeOutcome;
    SyncDrawOutcome? lastOutcome;

    try {
      for (final gameType in LotteryGameType.values) {
        try {
          final outcome = await _drawRepository.syncLatestDraw(
            gameType: gameType,
          );
          syncedDraws[gameType] = outcome.draw;
          if (outcome.replacedManualDraw &&
              (outcome.diff?.hasDivergence ?? false)) {
            divergentOutcome ??= outcome;
          }
          if (gameType == _activeGameType) {
            activeOutcome = outcome;
          }
          lastOutcome = outcome;
        } catch (error) {
          errors.add('${gameType.spec.displayName}: $error');
        }
      }

      final merged = Map<LotteryGameType, DrawResult>.from(
        _latestDrawsByGameType,
      );
      for (final entry in syncedDraws.entries) {
        final current = merged[entry.key];
        if (current == null ||
            entry.value.contestNumber >= current.contestNumber) {
          merged[entry.key] = entry.value;
        }
      }

      _latestDrawsByGameType = Map.unmodifiable(merged);
      _lastSyncOutcome = divergentOutcome ?? activeOutcome ?? lastOutcome;
      _recomputeLatestResults();

      if (errors.isNotEmpty) {
        _errorMessage =
            'Não foi possível sincronizar todas as modalidades (${errors.join('; ')})';
      }
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Simula um sorteio contra bilhetes ativos e favoritos sem gravar no banco.
  SimulationResult simulateNumbers(
    List<int> drawnNumbers, {
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
  }) {
    final ticketResults = _checkTicketUseCase.simulateDrawAgainstTickets(
      drawnNumbers: drawnNumbers,
      tickets: _tickets,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
    );
    final favoriteResults = _checkTicketUseCase.simulateDrawAgainstFavorites(
      drawnNumbers: drawnNumbers,
      favorites: _favorites,
      gameType: gameType,
      secondaryNumbers: secondaryNumbers,
    );
    return (tickets: ticketResults, favorites: favoriteResults);
  }

  /// Salva um resultado manual provisório no banco local.
  Future<void> saveManualProvisional({
    required int contestNumber,
    required List<int> numbers,
    DateTime? drawDate,
    double? senaPrize,
    double? quinaPrize,
    double? quadraPrize,
    LotteryGameType gameType = LotteryGameType.megaSena,
    List<int>? secondaryNumbers,
    List<PrizeTierResult>? prizeTiers,
    List<PrizeTierResult>? secondaryPrizeTiers,
  }) async {
    _errorMessage = null;
    try {
      final manualDraw = DrawResult.manualProvisional(
        contestNumber: contestNumber,
        numbers: numbers,
        gameType: gameType,
        secondaryNumbers: secondaryNumbers,
        drawDate: drawDate ?? DateTime.now(),
        senaPrize: senaPrize,
        quinaPrize: quinaPrize,
        quadraPrize: quadraPrize,
        prizeTiers: prizeTiers,
        secondaryPrizeTiers: secondaryPrizeTiers,
      );
      await _drawRepository.saveManualDraw(manualDraw);
      if (_lastSyncOutcome?.draw.gameType == gameType &&
          _lastSyncOutcome?.draw.contestNumber == contestNumber) {
        _lastSyncOutcome = null;
      }
      _safeNotify();
    } catch (error) {
      _errorMessage = 'Não foi possível salvar o resultado manual: $error';
      _safeNotify();
      rethrow;
    }
  }

  /// Dispensa o banner de alerta de divergência exibido após sincronização.
  void dismissDivergenceAlert() {
    if (_lastSyncOutcome == null) return;
    _lastSyncOutcome = null;
    _safeNotify();
  }

  void _recomputeLatestResults() {
    if (_latestDrawsByGameType.isEmpty) {
      _latestContestResults = const [];
      return;
    }

    final results = <TicketContestCheckResult>[];
    for (final ticket in _tickets) {
      final draw = _latestDrawsByGameType[ticket.gameType];
      if (draw == null) continue;
      if (!ticket.coversContest(draw.contestNumber)) continue;
      results.add(
        _checkTicketUseCase.checkTicketAgainstDraw(
          ticket: ticket,
          draw: draw,
        ),
      );
    }
    _latestContestResults = List.unmodifiable(results);
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _allDrawsSubscription?.cancel();
    _ticketsSubscription?.cancel();
    _favoritesSubscription?.cancel();
    super.dispose();
  }
}
