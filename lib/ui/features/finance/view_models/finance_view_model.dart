import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/financial_summary.dart';
import '../../../../domain/models/lottery_game_type.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/financial_summary_use_case.dart';

/// Filtros por modalidade de bilhete no balanço financeiro.
enum TicketModalityFilter {
  all('Todos'),
  single('Avulso'),
  teimosinha('Teimosinha'),
  bolao('Bolão');

  const TicketModalityFilter(this.label);

  final String label;
}

/// ViewModel responsável exclusivamente pelo balanço financeiro dos bilhetes.
class FinanceViewModel extends ChangeNotifier {
  FinanceViewModel({
    required this._ticketRepository,
    required this._drawRepository,
    FinancialSummaryUseCase? financialSummaryUseCase,
    LotteryGameType? initialGameTypeFilter,
  }) : _financialSummaryUseCase =
           financialSummaryUseCase ?? const FinancialSummaryUseCase(),
       _gameTypeFilter = initialGameTypeFilter {
    _ticketsSubscription = _ticketRepository.watchAllTickets().listen(
      (tickets) {
        _tickets = tickets;
        _recalculateSummary();
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar bilhetes: $error';
        _safeNotify();
      },
    );

    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        _drawsByKey = Map.unmodifiable({
          for (final draw in draws) (draw.gameType, draw.contestNumber): draw,
        });
        _recalculateSummary();
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar resultados: $error';
        _safeNotify();
      },
    );
  }

  final TicketRepository _ticketRepository;
  final DrawRepository _drawRepository;
  final FinancialSummaryUseCase _financialSummaryUseCase;

  StreamSubscription<List<Ticket>>? _ticketsSubscription;
  StreamSubscription<List<DrawResult>>? _drawsSubscription;

  List<Ticket> _tickets = const [];
  Map<(LotteryGameType, int), DrawResult> _drawsByKey = const {};
  TicketModalityFilter _filter = TicketModalityFilter.all;
  LotteryGameType? _gameTypeFilter;
  FinancialSummary _summary = const FinancialSummary(
    totalTickets: 0,
    checkedContestsCount: 0,
    pendingContestsCount: 0,
    totalSpent: 0,
    totalWon: 0,
    netBalance: 0,
    roiPercent: null,
    totalSenas: 0,
    totalQuinas: 0,
    totalQuadras: 0,
    pendingPrizeConfirmations: 0,
  );
  Map<LotteryGameType, FinancialSummary> _summaryByGameType = const {};
  String? _errorMessage;
  bool _disposed = false;

  TicketModalityFilter get filter => _filter;
  LotteryGameType? get gameTypeFilter => _gameTypeFilter;
  FinancialSummary get summary => _summary;
  Map<LotteryGameType, FinancialSummary> get summaryByGameType =>
      _summaryByGameType;
  String? get errorMessage => _errorMessage;

  /// Atualiza o filtro de tipo de bilhete e recalcula o balanço financeiro.
  void setFilter(TicketModalityFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    _recalculateSummary();
    _safeNotify();
  }

  /// Atualiza o filtro de modalidade de loteria (`null` = Todas) e recalcula o balanço.
  void setGameTypeFilter(LotteryGameType? gameType) {
    if (_gameTypeFilter == gameType) return;
    _gameTypeFilter = gameType;
    _recalculateSummary();
    _safeNotify();
  }

  /// Limpa a mensagem de erro atual.
  void clearError() {
    _errorMessage = null;
    _safeNotify();
  }

  List<Ticket> _filteredTickets() {
    final Iterable<Ticket> byGameType = _gameTypeFilter == null
        ? _tickets
        : _tickets.where((t) => t.gameType == _gameTypeFilter);

    return switch (_filter) {
      TicketModalityFilter.all => byGameType.toList(growable: false),
      TicketModalityFilter.single => byGameType
          .where((t) => !t.isTeimosinha && !t.isBolao)
          .toList(growable: false),
      TicketModalityFilter.teimosinha => byGameType
          .where((t) => t.isTeimosinha)
          .toList(growable: false),
      TicketModalityFilter.bolao => byGameType
          .where((t) => t.isBolao)
          .toList(growable: false),
    };
  }

  void _recalculateSummary() {
    final filtered = _filteredTickets();
    _summary = _financialSummaryUseCase.calculateMultiLottery(
      tickets: filtered,
      drawsByKey: _drawsByKey,
    );
    _summaryByGameType = _financialSummaryUseCase.calculateByGameType(
      tickets: filtered,
      drawsByKey: _drawsByKey,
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
    _ticketsSubscription?.cancel();
    _drawsSubscription?.cancel();
    super.dispose();
  }
}
