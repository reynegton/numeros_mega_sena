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
import '../../../../domain/models/lottery_game_type.dart';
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
    LotteryGameType? initialGameTypeFilter,
  }) : _activeGameTypeFilter = initialGameTypeFilter {
    _favoritesSubscription = _favoriteRepository.watchAllFavorites().listen(
      (items) {
        _favorites = List.unmodifiable(items);
        _notifySafely();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifySafely();
      },
    );

    _drawsSubscription = _drawRepository.watchAllDraws().listen(
      (draws) {
        final latestByType = <LotteryGameType, DrawResult>{};
        for (final draw in draws) {
          final existing = latestByType[draw.gameType];
          if (existing == null || draw.contestNumber > existing.contestNumber) {
            latestByType[draw.gameType] = draw;
          }
        }
        _latestDrawsByGameType = Map.unmodifiable(latestByType);
        _notifySafely();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        _notifySafely();
      },
    );

    _simpleBetPricesSubscription = _settingsRepository
        .watchAllSimpleBetPrices()
        .listen(
          (prices) {
            _simpleBetPrices = Map.unmodifiable(prices);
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
  StreamSubscription<List<DrawResult>>? _drawsSubscription;
  StreamSubscription<Map<LotteryGameType, double>>? _simpleBetPricesSubscription;

  bool _disposed = false;
  List<FavoriteGame> _favorites = const [];
  LotteryGameType? _activeGameTypeFilter;
  Map<LotteryGameType, DrawResult> _latestDrawsByGameType = const {};
  Map<LotteryGameType, double> _simpleBetPrices =
      Map<LotteryGameType, double>.unmodifiable({
        for (final gameType in LotteryGameType.values)
          gameType: gameType.spec.defaultSimpleBetPrice,
      });
  String? _errorMessage;

  /// Lista completa de favoritos persistidos, sem filtro de modalidade.
  List<FavoriteGame> get allFavorites => _favorites;

  /// Lista de favoritos filtrada por [activeGameTypeFilter].
  List<FavoriteGame> get filteredFavorites {
    if (_activeGameTypeFilter == null) return _favorites;
    return List.unmodifiable(
      _favorites.where((f) => f.gameType == _activeGameTypeFilter),
    );
  }

  /// Lista de favoritos exibida (respeitando [activeGameTypeFilter]).
  List<FavoriteGame> get favorites => filteredFavorites;

  /// Filtro de modalidade de loteria ativo (`null` = Todas).
  LotteryGameType? get activeGameTypeFilter => _activeGameTypeFilter;

  /// Mapa com o último sorteio conhecido para cada modalidade.
  Map<LotteryGameType, DrawResult> get latestDrawsByGameType =>
      _latestDrawsByGameType;

  /// Último sorteio conhecido da modalidade filtrada (ou Mega-Sena).
  DrawResult? get latestDraw =>
      _latestDrawsByGameType[_activeGameTypeFilter ?? LotteryGameType.megaSena];

  /// Último sorteio conhecido para [gameType].
  DrawResult? latestDrawFor(LotteryGameType gameType) =>
      _latestDrawsByGameType[gameType];

  /// Mapa com os preços da aposta simples configurados por modalidade.
  Map<LotteryGameType, double> get simpleBetPrices => _simpleBetPrices;

  /// Preço da aposta simples configurado para [gameType].
  double simpleBetPriceFor(LotteryGameType gameType) =>
      _simpleBetPrices[gameType] ?? gameType.spec.defaultSimpleBetPrice;

  /// Preço da aposta simples da modalidade filtrada (ou Mega-Sena).
  double get simpleBetPrice =>
      simpleBetPriceFor(_activeGameTypeFilter ?? LotteryGameType.megaSena);

  String? get errorMessage => _errorMessage;

  /// Altera o filtro de modalidade (`null` = Todas) e notifica os ouvintes.
  void setGameTypeFilter(LotteryGameType? gameType) {
    if (_activeGameTypeFilter == gameType) return;
    _activeGameTypeFilter = gameType;
    _notifySafely();
  }

  /// Número sugerido para o próximo concurso baseado no último sorteio da modalidade filtrada (ou Mega-Sena).
  int get suggestedNextContest =>
      suggestedNextContestFor(_activeGameTypeFilter ?? LotteryGameType.megaSena);

  /// Número sugerido para o próximo concurso de [gameType].
  int suggestedNextContestFor(LotteryGameType gameType) {
    final latest = _latestDrawsByGameType[gameType];
    if (latest == null) return 1;
    final nextFromApi = latest.nextContestNumber;
    if (nextFromApi != null && nextFromApi > latest.contestNumber) {
      return nextFromApi;
    }
    return latest.contestNumber + 1;
  }

  /// Calcula o custo teórico para apostar um favorito por [contestCount] concurso(s).
  double calculateCost(FavoriteGame favorite, {int contestCount = 1}) {
    return _prizeCalculator.calculateGameCost(
          favorite.numbers.length,
          simpleBetPrice: simpleBetPriceFor(favorite.gameType),
          gameType: favorite.gameType,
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

  /// Converte um jogo favorito em bilhete real para o próximo concurso sugerido da sua modalidade.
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
      startContest: suggestedNextContestFor(favorite.gameType),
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

  /// Confere um jogo favorito contra o último concurso disponível da sua modalidade.
  GameCheckResult? checkAgainstLatest(FavoriteGame favorite) {
    final latest = _latestDrawsByGameType[favorite.gameType];
    if (latest == null) return null;

    return _checkTicketUseCase.checkGame(
      game: TicketGame(
        id: favorite.id,
        numbers: favorite.numbers,
        label: favorite.name,
        gameType: favorite.gameType,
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
    _drawsSubscription?.cancel();
    _simpleBetPricesSubscription?.cancel();
    super.dispose();
  }
}
