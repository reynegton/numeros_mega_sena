import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../data/services/backup_service.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/financial_summary.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/financial_summary_use_case.dart';
import '../../../../domain/use_cases/prize_calculator.dart';

/// Filtros por modalidade de bilhete no balanço financeiro.
enum TicketModalityFilter {
  all('Todos'),
  single('Avulso'),
  teimosinha('Teimosinha'),
  bolao('Bolão');

  const TicketModalityFilter(this.label);

  final String label;
}

/// ViewModel responsável pelo balanço financeiro, backup/exportação e preferências.
class FinanceSettingsViewModel extends ChangeNotifier {
  FinanceSettingsViewModel({
    required this._ticketRepository,
    required this._drawRepository,
    required this._favoriteGameRepository,
    required this._settingsRepository,
    BackupService? backupService,
    FinancialSummaryUseCase? financialSummaryUseCase,
  }) : _backupService = backupService ?? const BackupService(),
       _financialSummaryUseCase =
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

    _priceSubscription = _settingsRepository.watchSimpleBetPrice().listen(
      (price) {
        _simpleBetPrice = price;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar valor da aposta: $error';
        _safeNotify();
      },
    );

    _themeSubscription = _settingsRepository.watchThemeMode().listen(
      (mode) {
        _themeMode = mode;
        _safeNotify();
      },
      onError: (Object error) {
        _errorMessage = 'Erro ao carregar tema: $error';
        _safeNotify();
      },
    );
  }

  final TicketRepository _ticketRepository;
  final DrawRepository _drawRepository;
  final FavoriteGameRepository _favoriteGameRepository;
  final SettingsRepository _settingsRepository;
  final BackupService _backupService;
  final FinancialSummaryUseCase _financialSummaryUseCase;

  StreamSubscription<List<Ticket>>? _ticketsSubscription;
  StreamSubscription<List<DrawResult>>? _drawsSubscription;
  StreamSubscription<double>? _priceSubscription;
  StreamSubscription<String>? _themeSubscription;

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
  double _simpleBetPrice = PrizeCalculator.defaultSimpleBetPrice;
  String _themeMode = SettingsRepository.defaultThemeMode;
  String? _statusMessage;
  String? _errorMessage;
  bool _isBusy = false;
  bool _disposed = false;

  TicketModalityFilter get filter => _filter;
  FinancialSummary get summary => _summary;
  double get simpleBetPrice => _simpleBetPrice;
  String get themeMode => _themeMode;
  String? get statusMessage => _statusMessage;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _isBusy;

  void setFilter(TicketModalityFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    _recalculateSummary();
    _safeNotify();
  }

  Future<void> updateSimpleBetPrice(double price) async {
    if (price.isNaN || !price.isFinite || price < 0) {
      _errorMessage = 'Informe um valor válido maior ou igual a zero.';
      _statusMessage = null;
      _safeNotify();
      return;
    }

    _errorMessage = null;
    try {
      await _settingsRepository.setSimpleBetPrice(price);
      _simpleBetPrice = price;
      _statusMessage = 'Valor da aposta simples atualizado.';
    } catch (error) {
      _errorMessage = 'Erro ao atualizar valor da aposta: $error';
    }
    _safeNotify();
  }

  Future<void> updateThemeMode(String mode) async {
    _errorMessage = null;
    try {
      await _settingsRepository.setThemeMode(mode);
      _themeMode = mode;
      _statusMessage = 'Tema atualizado.';
    } catch (error) {
      _errorMessage = 'Erro ao atualizar tema: $error';
    }
    _safeNotify();
  }

  Future<String> buildBackupJson() async {
    final tickets = await _ticketRepository.getAllTickets();
    final favorites = await _favoriteGameRepository.getAllFavorites();
    final allDraws = await _drawRepository.getAllDraws();
    final manualDraws = allDraws
        .where((draw) => draw.isProvisionalManual)
        .toList();
    final settings = await _settingsRepository.getAllSettings();

    return _backupService.exportToJson(
      tickets: tickets,
      favorites: favorites,
      manualDraws: manualDraws,
      settings: settings,
    );
  }

  Future<String> buildTicketsCsv() async {
    final tickets = await _ticketRepository.getAllTickets();
    return _backupService.exportTicketsToCsv(tickets);
  }

  Future<void> restoreFromBackupJson(String jsonContent) async {
    _isBusy = true;
    _errorMessage = null;
    _statusMessage = null;
    _safeNotify();

    try {
      final snapshot = _backupService.importFromJson(jsonContent);
      await _ticketRepository.replaceAllTickets(snapshot.tickets);
      await _favoriteGameRepository.replaceAllFavorites(snapshot.favorites);
      for (final draw in snapshot.manualDraws) {
        await _drawRepository.saveManualDraw(draw);
      }
      await _settingsRepository.restoreSettings(snapshot.settings);

      _tickets = await _ticketRepository.getAllTickets();
      final draws = await _drawRepository.getAllDraws();
      _drawsByContest = {for (final draw in draws) draw.contestNumber: draw};
      _simpleBetPrice = await _settingsRepository.getSimpleBetPrice();
      _themeMode = await _settingsRepository.getThemeMode();
      _recalculateSummary();

      _statusMessage =
          'Backup restaurado: ${snapshot.tickets.length} bilhete(s), '
          '${snapshot.favorites.length} favorito(s) e '
          '${snapshot.manualDraws.length} sorteio(s) manual(is).';
    } on BackupFormatException catch (error) {
      _errorMessage = error.message;
    } catch (error) {
      _errorMessage = 'Falha ao restaurar backup: $error';
    } finally {
      _isBusy = false;
      _safeNotify();
    }
  }

  void setStatusMessage(String? message) {
    _statusMessage = message;
    if (message != null) {
      _errorMessage = null;
    }
    _safeNotify();
  }

  void setErrorMessage(String? message) {
    _errorMessage = message;
    if (message != null) {
      _statusMessage = null;
    }
    _safeNotify();
  }

  void clearMessages() {
    _statusMessage = null;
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
    _priceSubscription?.cancel();
    _themeSubscription?.cancel();
    super.dispose();
  }
}
