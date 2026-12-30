import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/lottery_game_type.dart';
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
    LotteryGameType? initialGameTypeFilter,
  }) : _activeGameTypeFilter = initialGameTypeFilter {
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
        _drawsByKey = Map.unmodifiable({
          for (final draw in draws) (draw.gameType, draw.contestNumber): draw,
        });
        _rebuildDrawsDerived();
        _notifyIfAlive();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifyIfAlive();
      },
    );

    _priceSubscription = _settingsRepository.watchAllSimpleBetPrices().listen(
      (prices) {
        _simpleBetPrices = Map.unmodifiable(prices);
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
  StreamSubscription<Map<LotteryGameType, double>>? _priceSubscription;

  List<Ticket> _tickets = const [];
  Map<(LotteryGameType, int), DrawResult> _drawsByKey = const {};
  Map<int, DrawResult> _drawsByContest = const {};
  Map<LotteryGameType, double> _simpleBetPrices =
      Map<LotteryGameType, double>.unmodifiable({
        for (final gameType in LotteryGameType.values)
          gameType: gameType.spec.defaultSimpleBetPrice,
      });
  int? _latestContestNumber;
  TicketFilter _activeFilter = TicketFilter.all;
  LotteryGameType? _activeGameTypeFilter;
  bool _hasLoadedTickets = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Lista completa de bilhetes persistidos.
  List<Ticket> get tickets => List.unmodifiable(_tickets);

  /// Mapa de sorteios indexado por `(gameType, contestNumber)` sem colisão entre modalidades.
  Map<(LotteryGameType, int), DrawResult> get drawsByKey => _drawsByKey;

  /// Mapa de sorteios indexado por número do concurso da modalidade filtrada (ou Mega-Sena).
  Map<int, DrawResult> get drawsByContest => _drawsByContest;

  /// Mapa com o preço configurado da aposta simples para cada modalidade.
  Map<LotteryGameType, double> get simpleBetPrices => _simpleBetPrices;

  /// Valor atual da aposta simples para [gameType].
  double simpleBetPriceFor(LotteryGameType gameType) =>
      _simpleBetPrices[gameType] ?? gameType.spec.defaultSimpleBetPrice;

  /// Valor atual da aposta simples da modalidade filtrada (ou Mega-Sena).
  double get simpleBetPrice =>
      simpleBetPriceFor(_activeGameTypeFilter ?? LotteryGameType.megaSena);

  /// Filtro de tipo de aposta ativo na listagem.
  TicketFilter get activeFilter => _activeFilter;

  /// Filtro de modalidade de loteria ativo na listagem (`null` = Todas).
  LotteryGameType? get activeGameTypeFilter => _activeGameTypeFilter;

  /// Maior número de concurso disponível localmente para a modalidade filtrada (ou Mega-Sena).
  int? get latestContestNumber => _latestContestNumber;

  /// Próximo concurso sugerido ao cadastrar um novo bilhete na modalidade filtrada (ou Mega-Sena).
  int get suggestedNextContest =>
      suggestedNextContestFor(_activeGameTypeFilter ?? LotteryGameType.megaSena);

  /// Próximo concurso sugerido para [gameType].
  int suggestedNextContestFor(LotteryGameType gameType) {
    DrawResult? latestDraw;
    for (final entry in _drawsByKey.entries) {
      if (entry.key.$1 != gameType) continue;
      final candidate = entry.value;
      if (latestDraw == null ||
          candidate.contestNumber > latestDraw.contestNumber) {
        latestDraw = candidate;
      }
    }
    if (latestDraw == null) return 1;
    final nextFromApi = latestDraw.nextContestNumber;
    if (nextFromApi != null && nextFromApi > latestDraw.contestNumber) {
      return nextFromApi;
    }
    return latestDraw.contestNumber + 1;
  }

  /// Indica se a primeira carga de bilhetes já foi concluída.
  bool get isLoading => !_hasLoadedTickets;

  /// Última mensagem de erro reportada pelos streams, se houver.
  String? get errorMessage => _errorMessage;

  /// Lista de bilhetes filtrada por [activeGameTypeFilter] e [activeFilter].
  List<Ticket> get filteredTickets {
    final Iterable<Ticket> byGameType = _activeGameTypeFilter == null
        ? _tickets
        : _tickets.where((t) => t.gameType == _activeGameTypeFilter);

    return switch (_activeFilter) {
      TicketFilter.all => List.unmodifiable(byGameType),
      TicketFilter.single => List.unmodifiable(
        byGameType.where((t) => !t.isTeimosinha && !t.isBolao),
      ),
      TicketFilter.teimosinha => List.unmodifiable(
        byGameType.where((t) => t.isTeimosinha),
      ),
      TicketFilter.bolao => List.unmodifiable(
        byGameType.where((t) => t.isBolao),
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

  /// Altera o filtro de tipo de aposta ativo e notifica os ouvintes.
  void setFilter(TicketFilter filter) {
    if (_activeFilter == filter) return;
    _activeFilter = filter;
    _notifyIfAlive();
  }

  /// Altera o filtro de modalidade de loteria ativo (`null` = Todas) e notifica os ouvintes.
  void setGameTypeFilter(LotteryGameType? gameType) {
    if (_activeGameTypeFilter == gameType) return;
    _activeGameTypeFilter = gameType;
    _rebuildDrawsDerived();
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

  /// Analisa texto em lote usando [BulkGameParser] para a modalidade informada.
  BulkParseResult parseBulkText(
    String text, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    return _bulkGameParser.parse(text, gameType: gameType);
  }

  /// Alias explícito para parsing em lote por modalidade.
  BulkParseResult parseBulkGames(
    String text, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    return parseBulkText(text, gameType: gameType);
  }

  /// Calcula o custo teórico total para os tamanhos de jogos, concursos e modalidade informados.
  double calculateTheoreticalCost(
    List<int> gameSizes,
    int contestCount, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) {
    if (gameSizes.isEmpty) return 0.0;
    final effectiveContestCount = contestCount < 1 ? 1 : contestCount;
    return _prizeCalculator.calculateTicketTheoreticalCost(
      gameNumberCounts: gameSizes,
      contestCount: effectiveContestCount,
      simpleBetPrice: simpleBetPriceFor(gameType),
      gameType: gameType,
    );
  }

  /// Confere [ticket] para cada concurso coberto por ele na sua respectiva modalidade.
  List<TicketContestStatus> checkTicketForContests(Ticket ticket) {
    return ticket.coveredContests
        .map((contest) {
          final draw = _drawsByKey[(ticket.gameType, contest)];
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

  void _rebuildDrawsDerived() {
    final targetType = _activeGameTypeFilter ?? LotteryGameType.megaSena;
    final byContest = <int, DrawResult>{};
    int? maxContest;
    for (final entry in _drawsByKey.entries) {
      if (entry.key.$1 != targetType) continue;
      final contest = entry.key.$2;
      byContest[contest] = entry.value;
      if (maxContest == null || contest > maxContest) {
        maxContest = contest;
      }
    }
    _drawsByContest = Map.unmodifiable(byContest);
    _latestContestNumber = maxContest;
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
