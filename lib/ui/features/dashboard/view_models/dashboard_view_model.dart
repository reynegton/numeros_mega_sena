import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/check_ticket_use_case.dart';

/// Resultado da simulação instantânea ("Modo Ansiedade") sem persistência.
typedef SimulationResult = ({
  List<TicketContestCheckResult> tickets,
  List<GameCheckResult> favorites,
});

/// ViewModel do Dashboard: observa último concurso, bilhetes e favoritos,
/// sincroniza com a API e coordena simulação e cadastro manual provisório.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._drawRepository,
    required this._ticketRepository,
    required this._favoriteGameRepository,
    CheckTicketUseCase? checkTicketUseCase,
  }) : _checkTicketUseCase = checkTicketUseCase ?? const CheckTicketUseCase() {
    _latestDrawSubscription = _drawRepository.watchLatestDraw().listen(
      (draw) {
        _latestDraw = draw;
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

  StreamSubscription<DrawResult?>? _latestDrawSubscription;
  StreamSubscription<List<Ticket>>? _ticketsSubscription;
  StreamSubscription<List<FavoriteGame>>? _favoritesSubscription;

  DrawResult? _latestDraw;
  List<TicketContestCheckResult> _latestContestResults = const [];
  List<Ticket> _tickets = const [];
  List<FavoriteGame> _favorites = const [];
  bool _isSyncing = false;
  String? _errorMessage;
  SyncDrawOutcome? _lastSyncOutcome;
  bool _disposed = false;

  DrawResult? get latestDraw => _latestDraw;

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

  int get suggestedNextContest => (_latestDraw?.contestNumber ?? 0) + 1;

  /// Sincroniza o último resultado oficial via API pública e atualiza o banco.
  Future<void> syncLatest() async {
    if (_isSyncing) return;

    _isSyncing = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final outcome = await _drawRepository.syncLatestDraw();
      _lastSyncOutcome = outcome;
      if (_latestDraw == null ||
          outcome.draw.contestNumber >= _latestDraw!.contestNumber) {
        _latestDraw = outcome.draw;
        _recomputeLatestResults();
      }
    } catch (error) {
      _errorMessage = 'Não foi possível sincronizar o último concurso: $error';
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Simula um sorteio contra bilhetes ativos e favoritos sem gravar no banco.
  SimulationResult simulateNumbers(List<int> drawnNumbers) {
    final ticketResults = _checkTicketUseCase.simulateDrawAgainstTickets(
      drawnNumbers: drawnNumbers,
      tickets: _tickets,
    );
    final favoriteResults = _checkTicketUseCase.simulateDrawAgainstFavorites(
      drawnNumbers: drawnNumbers,
      favorites: _favorites,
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
  }) async {
    _errorMessage = null;
    try {
      final manualDraw = DrawResult.manualProvisional(
        contestNumber: contestNumber,
        numbers: numbers,
        drawDate: drawDate ?? DateTime.now(),
        senaPrize: senaPrize,
        quinaPrize: quinaPrize,
        quadraPrize: quadraPrize,
      );
      await _drawRepository.saveManualDraw(manualDraw);
      if (_lastSyncOutcome?.draw.contestNumber == contestNumber) {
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
    final draw = _latestDraw;
    if (draw == null) {
      _latestContestResults = const [];
      return;
    }

    _latestContestResults = List.unmodifiable(
      _tickets
          .where((ticket) => ticket.coversContest(draw.contestNumber))
          .map(
            (ticket) => _checkTicketUseCase.checkTicketAgainstDraw(
              ticket: ticket,
              draw: draw,
            ),
          )
          .toList(growable: false),
    );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _latestDrawSubscription?.cancel();
    _ticketsSubscription?.cancel();
    _favoritesSubscription?.cancel();
    super.dispose();
  }
}
