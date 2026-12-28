import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/bulk_game_parser.dart';
import '../../../../domain/use_cases/check_ticket_use_case.dart';
import '../../../../domain/use_cases/prize_calculator.dart';

/// Filtros disponíveis para a listagem de bilhetes.
enum TicketFilter { all, single, teimosinha, bolao }

/// Resultado de conferência de um bilhete para um único concurso coberto.
class TicketContestStatus {
  const TicketContestStatus({
    required this.contestNumber,
    this.drawResult,
    this.checkResult,
  });

  final int contestNumber;
  final DrawResult? drawResult;
  final TicketContestCheckResult? checkResult;

  bool get hasDraw => drawResult != null;
}

/// ViewModel responsável pela listagem, filtragem, cadastro e conferência de bilhetes.
class TicketsViewModel extends ChangeNotifier {
  TicketsViewModel({
    required this._ticketRepository,
    required this._drawRepository,
    required this._settingsRepository,
    this._checkTicketUseCase = const CheckTicketUseCase(),
    this._bulkGameParser = const BulkGameParser(),
    this._prizeCalculator = const PrizeCalculator(),
  }) {
    _ticketsSubscription = _ticketRepository.watchAllTickets().listen(
      (items) {
        _tickets = items;
        _hasLoadedTickets = true;
        _notifyIfAlive();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _hasLoadedTickets = true;
        _notifyIfAlive();
      },
    );

    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        _drawsByContest = {
          for (final draw in draws) draw.contestNumber: draw,
        };
        _latestContestNumber = draws.isEmpty
            ? null
            : draws
                  .map((draw) => draw.contestNumber)
                  .reduce((a, b) => a > b ? a : b);
        _notifyIfAlive();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifyIfAlive();
      },
    );

    _priceSubscription = _settingsRepository.watchSimpleBetPrice().listen(
      (price) {
        _simpleBetPrice = price;
        _notifyIfAlive();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifyIfAlive();
      },
    );
  }

  final TicketRepository _ticketRepository;
  final DrawRepository _drawRepository;
  final SettingsRepository _settingsRepository;
  final CheckTicketUseCase _checkTicketUseCase;
  final BulkGameParser _bulkGameParser;
  final PrizeCalculator _prizeCalculator;

  StreamSubscription<List<Ticket>>? _ticketsSubscription;
  StreamSubscription<List<DrawResult>>? _drawsSubscription;
  StreamSubscription<double>? _priceSubscription;

  List<Ticket> _tickets = const [];
  Map<int, DrawResult> _drawsByContest = const {};
  double _simpleBetPrice = PrizeCalculator.defaultSimpleBetPrice;
  int? _latestContestNumber;
  TicketFilter _activeFilter = TicketFilter.all;
  bool _hasLoadedTickets = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Lista completa de bilhetes persistidos.
  List<Ticket> get tickets => List.unmodifiable(_tickets);

  /// Mapa de sorteios indexado por número do concurso.
  Map<int, DrawResult> get drawsByContest => Map.unmodifiable(_drawsByContest);

  /// Valor atual da aposta simples de 6 dezenas.
  double get simpleBetPrice => _simpleBetPrice;

  /// Filtro ativo na listagem.
  TicketFilter get activeFilter => _activeFilter;

  /// Maior número de concurso disponível localmente.
  int? get latestContestNumber => _latestContestNumber;

  /// Próximo concurso sugerido ao cadastrar um novo bilhete.
  int get suggestedNextContest {
    final latest = _latestContestNumber;
    if (latest == null) return 1;
    final latestDraw = _drawsByContest[latest];
    final nextFromApi = latestDraw?.nextContestNumber;
    if (nextFromApi != null && nextFromApi > latest) {
      return nextFromApi;
    }
    return latest + 1;
  }

  /// Indica se a primeira carga de bilhetes já foi concluída.
  bool get isLoading => !_hasLoadedTickets;

  /// Última mensagem de erro reportada pelos streams, se houver.
  String? get errorMessage => _errorMessage;

  /// Lista de bilhetes filtrada de acordo com [activeFilter].
  List<Ticket> get filteredTickets {
    return switch (_activeFilter) {
      TicketFilter.all => List.unmodifiable(_tickets),
      TicketFilter.single => List.unmodifiable(
        _tickets.where((t) => !t.isTeimosinha && !t.isBolao),
      ),
      TicketFilter.teimosinha => List.unmodifiable(
        _tickets.where((t) => t.isTeimosinha),
      ),
      TicketFilter.bolao => List.unmodifiable(
        _tickets.where((t) => t.isBolao),
      ),
    };
  }

  /// Busca um bilhete pelo [id] na lista carregada.
  Ticket? findTicketById(String id) {
    for (final ticket in _tickets) {
      if (ticket.id == id) return ticket;
    }
    return null;
  }

  /// Altera o filtro ativo e notifica os ouvintes.
  void setFilter(TicketFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    _notifyIfAlive();
  }

  /// Persiste um bilhete (criação ou edição).
  Future<void> saveTicket(Ticket ticket) {
    return _ticketRepository.saveTicket(ticket);
  }

  /// Remove um bilhete pelo [id].
  Future<void> deleteTicket(String id) {
    return _ticketRepository.deleteTicket(id);
  }

  /// Analisa texto em lote usando [BulkGameParser].
  BulkParseResult parseBulkText(String text) {
    return _bulkGameParser.parse(text);
  }

  /// Calcula o custo teórico total para os tamanhos de jogos e concursos informados.
  double calculateTheoreticalCost(List<int> gameSizes, int contestCount) {
    if (gameSizes.isEmpty) return 0.0;
    final effectiveContestCount = contestCount < 1 ? 1 : contestCount;
    return _prizeCalculator.calculateTicketTheoreticalCost(
      gameNumberCounts: gameSizes,
      contestCount: effectiveContestCount,
      simpleBetPrice: _simpleBetPrice,
    );
  }

  /// Confere [ticket] para cada concurso coberto por ele.
  List<TicketContestStatus> checkTicketForContests(Ticket ticket) {
    return ticket.coveredContests
        .map((contest) {
          final draw = _drawsByContest[contest];
          final check = draw == null
              ? null
              : _checkTicketUseCase.checkTicketAgainstDraw(
                  ticket: ticket,
                  draw: draw,
                );
          return TicketContestStatus(
            contestNumber: contest,
            drawResult: draw,
            checkResult: check,
          );
        })
        .toList(growable: false);
  }

  void _notifyIfAlive() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticketsSubscription?.cancel();
    _drawsSubscription?.cancel();
    _priceSubscription?.cancel();
    super.dispose();
  }
}
