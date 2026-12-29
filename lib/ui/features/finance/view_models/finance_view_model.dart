import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/financial_summary.dart';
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
  }) : _financialSummaryUseCase =
           financialSummaryUseCase ?? const FinancialSummaryUseCase() {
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
        _drawsByContest = {for (final draw in draws) draw.contestNumber: draw};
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
  Map<int, DrawResult> _drawsByContest = const {};
  TicketModalityFilter _filter = TicketModalityFilter.all;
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
  String? _errorMessage;
  bool _disposed = false;

  TicketModalityFilter get filter => _filter;
  FinancialSummary get summary => _summary;
  String? get errorMessage => _errorMessage;

  /// Atualiza o filtro de modalidade e recalcula o balanço financeiro.
  void setFilter(TicketModalityFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    _recalculateSummary();
    _safeNotify();
  }

  /// Limpa a mensagem de erro atual.
  void clearError() {
    _errorMessage = null;
    _safeNotify();
  }

  List<Ticket> _filteredTickets() {
    return switch (_filter) {
      TicketModalityFilter.all => _tickets,
      TicketModalityFilter.single =>
        _tickets.where((t) => !t.isTeimosinha && !t.isBolao).toList(),
      TicketModalityFilter.teimosinha =>
        _tickets.where((t) => t.isTeimosinha).toList(),
      TicketModalityFilter.bolao => _tickets.where((t) => t.isBolao).toList(),
    };
  }

  void _recalculateSummary() {
    _summary = _financialSummaryUseCase.calculate(
      tickets: _filteredTickets(),
      drawsByContest: _drawsByContest,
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
