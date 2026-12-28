import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../data/repositories/draw_repository.dart';
import '../../../../data/repositories/favorite_game_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../data/repositories/ticket_repository.dart';
import '../../../../domain/models/check_result.dart';
import '../../../../domain/models/draw_result.dart';
import '../../../../domain/models/favorite_game.dart';
import '../../../../domain/models/ticket.dart';
import '../../../../domain/use_cases/check_ticket_use_case.dart';
import '../../../../domain/use_cases/prize_calculator.dart';

/// ViewModel responsável pela gestão de jogos favoritos e conversão 1-clique em bilhetes.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel({
    required this._favoriteRepository,
    required this._ticketRepository,
    required this._drawRepository,
    required this._settingsRepository,
    this._checkTicketUseCase = const CheckTicketUseCase(),
    this._prizeCalculator = const PrizeCalculator(),
    this._uuid = const Uuid(),
  }) {
    _favoritesSubscription = _favoriteRepository.watchAllFavorites().listen(
      (items) {
        _favorites = items;
        _notifySafely();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifySafely();
      },
    );

    _latestDrawSubscription = _drawRepository.watchLatestDraw().listen(
      (draw) {
        _latestDraw = draw;
        _notifySafely();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifySafely();
      },
    );

    _simpleBetPriceSubscription = _settingsRepository
        .watchSimpleBetPrice()
        .listen(
          (price) {
            _simpleBetPrice = price;
            _notifySafely();
          },
          onError: (Object error) {
            _errorMessage = error.toString();
            _notifySafely();
          },
        );
  }

  final FavoriteGameRepository _favoriteRepository;
  final TicketRepository _ticketRepository;
  final DrawRepository _drawRepository;
  final SettingsRepository _settingsRepository;
  final CheckTicketUseCase _checkTicketUseCase;
  final PrizeCalculator _prizeCalculator;
  final Uuid _uuid;

  StreamSubscription<List<FavoriteGame>>? _favoritesSubscription;
  StreamSubscription<DrawResult?>? _latestDrawSubscription;
  StreamSubscription<double>? _simpleBetPriceSubscription;

  bool _disposed = false;
  List<FavoriteGame> _favorites = const [];
  DrawResult? _latestDraw;
  double _simpleBetPrice = PrizeCalculator.defaultSimpleBetPrice;
  String? _errorMessage;

  List<FavoriteGame> get favorites => _favorites;
  DrawResult? get latestDraw => _latestDraw;
  double get simpleBetPrice => _simpleBetPrice;
  String? get errorMessage => _errorMessage;

  /// Número sugerido para o próximo concurso baseado no último sorteio conhecido.
  int get suggestedNextContest {
    final latest = _latestDraw;
    if (latest == null) return 1;
    return latest.nextContestNumber ?? (latest.contestNumber + 1);
  }

  /// Calcula o custo teórico para apostar um favorito por [contestCount] concurso(s).
  double calculateCost(FavoriteGame favorite, {int contestCount = 1}) {
    return _prizeCalculator.calculateGameCost(
          favorite.numbers.length,
          simpleBetPrice: _simpleBetPrice,
        ) *
        contestCount;
  }

  /// Salva (cria ou atualiza) um jogo favorito.
  Future<void> saveFavorite(FavoriteGame favorite) async {
    _errorMessage = null;
    try {
      await _favoriteRepository.saveFavorite(favorite);
    } catch (error) {
      _errorMessage = error.toString();
      _notifySafely();
      rethrow;
    }
  }

  /// Exclui um jogo favorito pelo [id].
  Future<void> deleteFavorite(String id) async {
    _errorMessage = null;
    try {
      await _favoriteRepository.deleteFavorite(id);
    } catch (error) {
      _errorMessage = error.toString();
      _notifySafely();
      rethrow;
    }
  }

  /// Converte um jogo favorito em bilhete real para o próximo concurso sugerido.
  Future<Ticket> betFavoriteOnNextContest(
    FavoriteGame favorite, {
    int contestCount = 1,
    double? customAmountPaid,
  }) async {
    _errorMessage = null;
    final amountPaid =
        customAmountPaid ??
        calculateCost(favorite, contestCount: contestCount);

    final ticket = favorite.toTicket(
      ticketId: _uuid.v4(),
      gameId: _uuid.v4(),
      startContest: suggestedNextContest,
      contestCount: contestCount,
      amountPaid: amountPaid,
    );

    try {
      await _ticketRepository.saveTicket(ticket);
      return ticket;
    } catch (error) {
      _errorMessage = error.toString();
      _notifySafely();
      rethrow;
    }
  }

  /// Confere um jogo favorito contra o último concurso disponível, se houver.
  GameCheckResult? checkAgainstLatest(FavoriteGame favorite) {
    final latest = _latestDraw;
    if (latest == null) return null;

    return _checkTicketUseCase.checkGame(
      game: TicketGame(
        id: favorite.id,
        numbers: favorite.numbers,
        label: favorite.name,
      ),
      draw: latest,
    );
  }

  void _notifySafely() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _favoritesSubscription?.cancel();
    _latestDrawSubscription?.cancel();
    _simpleBetPriceSubscription?.cancel();
    super.dispose();
  }
}
