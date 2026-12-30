import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/data/repositories/draw_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/data/repositories/ticket_repository.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/ui/core/formatters/brl_formatter.dart';
import 'package:mega_sena_conferencia/ui/core/services/file_picker_service.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/lottery_selector.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/number_ball.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/volante_grid.dart';
import 'package:mega_sena_conferencia/ui/features/tickets/view_models/tickets_view_model.dart';
import 'package:mega_sena_conferencia/ui/features/tickets/views/ticket_detail_view.dart';
import 'package:mega_sena_conferencia/ui/features/tickets/views/ticket_form_dialog.dart';
import 'package:mega_sena_conferencia/ui/features/tickets/views/tickets_view.dart';
import 'package:provider/provider.dart';

class _FakeTicketRepository implements TicketRepository {
  _FakeTicketRepository([List<Ticket>? initial])
    : _items = List<Ticket>.from(initial ?? const []);

  final List<Ticket> _items;
  final _controller = StreamController<List<Ticket>>.broadcast();

  void _emit() {
    final sorted = List<Ticket>.from(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _controller.add(sorted);
  }

  @override
  Stream<List<Ticket>> watchAllTickets() async* {
    final sorted = List<Ticket>.from(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    yield sorted;
    yield* _controller.stream;
  }

  @override
  Future<List<Ticket>> getAllTickets() async {
    return List<Ticket>.from(_items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Ticket?> getTicketById(String id) async {
    for (final item in _items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<void> saveTicket(Ticket ticket) async {
    final index = _items.indexWhere((t) => t.id == ticket.id);
    if (index >= 0) {
      _items[index] = ticket;
    } else {
      _items.add(ticket);
    }
    _emit();
  }

  @override
  Future<void> deleteTicket(String id) async {
    _items.removeWhere((t) => t.id == id);
    _emit();
  }

  @override
  Future<void> replaceAllTickets(List<Ticket> tickets) async {
    _items
      ..clear()
      ..addAll(tickets);
    _emit();
  }

  Future<void> dispose() => _controller.close();
}

class _FakeDrawRepository implements DrawRepository {
  _FakeDrawRepository([List<DrawResult>? initial])
    : _items = List<DrawResult>.from(initial ?? const []);

  final List<DrawResult> _items;
  final _controller = StreamController<List<DrawResult>>.broadcast();

  @override
  Stream<List<DrawResult>> watchAllDraws() async* {
    yield List<DrawResult>.from(_items);
    yield* _controller.stream;
  }

  @override
  Stream<List<DrawResult>> watchDrawsFor(LotteryGameType gameType) {
    return watchAllDraws().map(
      (draws) => List<DrawResult>.unmodifiable(
        draws.where((draw) => draw.gameType == gameType),
      ),
    );
  }

  @override
  Stream<DrawResult?> watchLatestDraw({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async* {
    final matching = _items.where((d) => d.gameType == gameType);
    yield matching.isEmpty ? null : matching.first;
  }

  @override
  Future<DrawResult?> getDraw(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async {
    for (final draw in _items) {
      if (draw.gameType == gameType && draw.contestNumber == contestNumber) {
        return draw;
      }
    }
    return null;
  }

  @override
  Future<List<DrawResult>> getAllDraws({LotteryGameType? gameType}) async {
    if (gameType == null) {
      return List<DrawResult>.from(_items);
    }
    return _items.where((d) => d.gameType == gameType).toList();
  }

  @override
  Future<void> saveManualDraw(DrawResult draw) async {
    final index = _items.indexWhere(
      (d) => d.gameType == draw.gameType && d.contestNumber == draw.contestNumber,
    );
    if (index >= 0) {
      _items[index] = draw;
    } else {
      _items.add(draw);
    }
    _controller.add(List<DrawResult>.from(_items));
  }

  @override
  Future<bool> deleteManualDraw(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) async => false;

  @override
  Future<SyncDrawOutcome> syncContest(
    int contestNumber, {
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) => throw UnimplementedError();

  @override
  Future<int> syncFullCompactHistory({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) => throw UnimplementedError();

  @override
  Future<SyncDrawOutcome> syncLatestDraw({
    LotteryGameType gameType = LotteryGameType.megaSena,
  }) => throw UnimplementedError();

  @override
  Future<void> dispose() => _controller.close();
}

class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository();

  LotteryGameType _activeLottery = LotteryGameType.megaSena;
  final Map<LotteryGameType, double> _prices = {
    for (final gameType in LotteryGameType.values)
      gameType: gameType.spec.defaultSimpleBetPrice,
  };
  final _priceController = StreamController<double>.broadcast();
  final _allPricesController =
      StreamController<Map<LotteryGameType, double>>.broadcast();
  final _activeLotteryController =
      StreamController<LotteryGameType>.broadcast();

  @override
  Stream<LotteryGameType> watchActiveLottery() async* {
    yield _activeLottery;
    yield* _activeLotteryController.stream;
  }

  @override
  Future<LotteryGameType> getActiveLottery() async => _activeLottery;

  @override
  Future<void> setActiveLottery(LotteryGameType gameType) async {
    _activeLottery = gameType;
    _activeLotteryController.add(gameType);
  }

  @override
  Stream<double> watchSimpleBetPriceFor(LotteryGameType gameType) async* {
    yield _prices[gameType] ?? gameType.spec.defaultSimpleBetPrice;
    if (gameType == LotteryGameType.megaSena) {
      yield* _priceController.stream;
    } else {
      yield* _allPricesController.stream.map(
        (map) => map[gameType] ?? gameType.spec.defaultSimpleBetPrice,
      );
    }
  }

  @override
  Future<double> getSimpleBetPriceFor(LotteryGameType gameType) async =>
      _prices[gameType] ?? gameType.spec.defaultSimpleBetPrice;

  @override
  Future<void> setSimpleBetPriceFor(
    LotteryGameType gameType,
    double price,
  ) async {
    _prices[gameType] = price;
    if (gameType == LotteryGameType.megaSena) {
      _priceController.add(price);
    }
    _allPricesController.add(Map.unmodifiable(_prices));
  }

  @override
  Future<void> resetAllSimpleBetPrices() async {
    for (final gameType in LotteryGameType.values) {
      _prices[gameType] = gameType.spec.defaultSimpleBetPrice;
    }
    _priceController.add(_prices[LotteryGameType.megaSena]!);
    _allPricesController.add(Map.unmodifiable(_prices));
  }

  @override
  Stream<Map<LotteryGameType, double>> watchAllSimpleBetPrices() async* {
    yield Map.unmodifiable(_prices);
    yield* _allPricesController.stream;
  }

  @override
  Future<Map<LotteryGameType, double>> getAllSimpleBetPrices() async =>
      Map.unmodifiable(_prices);

  @override
  Stream<double> watchSimpleBetPrice() =>
      watchSimpleBetPriceFor(LotteryGameType.megaSena);

  @override
  Future<double> getSimpleBetPrice() =>
      getSimpleBetPriceFor(LotteryGameType.megaSena);

  @override
  Future<void> setSimpleBetPrice(double price) =>
      setSimpleBetPriceFor(LotteryGameType.megaSena, price);

  @override
  Stream<String> watchThemeMode() async* {
    yield SettingsRepository.defaultThemeMode;
  }

  @override
  Future<String> getThemeMode() async => SettingsRepository.defaultThemeMode;

  @override
  Future<void> setThemeMode(String mode) async {}

  @override
  Future<Map<String, String>> getAllSettings() async => {};

  @override
  Future<void> restoreSettings(Map<String, String> settings) async {}

  Future<void> dispose() async {
    await _priceController.close();
    await _allPricesController.close();
    await _activeLotteryController.close();
  }
}

class _FakeFilePickerService implements FilePickerService {
  _FakeFilePickerService({this.pickedContent, this.errorToThrow});

  String? pickedContent;
  Object? errorToThrow;
  String? lastDialogTitle;
  List<String>? lastAllowedExtensions;
  bool? lastAllowMalformed;
  int pickCallCount = 0;

  @override
  Future<String?> pickTextFile({
    required String dialogTitle,
    required List<String> allowedExtensions,
    bool allowMalformed = false,
  }) async {
    pickCallCount++;
    lastDialogTitle = dialogTitle;
    lastAllowedExtensions = List<String>.from(allowedExtensions);
    lastAllowMalformed = allowMalformed;
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return pickedContent;
  }

  @override
  Future<String?> saveTextFile({
    required String dialogTitle,
    required String fileName,
    required String content,
    required List<String> allowedExtensions,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  late _FakeTicketRepository ticketRepository;
  late _FakeDrawRepository drawRepository;
  late _FakeSettingsRepository settingsRepository;
  late TicketsViewModel viewModel;

  setUp(() {
    ticketRepository = _FakeTicketRepository();
    drawRepository = _FakeDrawRepository();
    settingsRepository = _FakeSettingsRepository();
    viewModel = TicketsViewModel(
      ticketRepository: ticketRepository,
      drawRepository: drawRepository,
      settingsRepository: settingsRepository,
    );
  });

  tearDown(() async {
    viewModel.dispose();
    await ticketRepository.dispose();
    await drawRepository.dispose();
    await settingsRepository.dispose();
  });

  Widget buildApp(Widget home) {
    return MaterialApp(
      theme: AppTheme.light,
      home: home,
    );
  }

  testWidgets('filtra bilhetes entre Todos, Avulso, Teimosinha e Bolão', (
    tester,
  ) async {
    await ticketRepository.saveTicket(
      Ticket(
        id: 'single-1',
        title: 'Bilhete Avulso A',
        startContest: 3100,
        contestCount: 1,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await ticketRepository.saveTicket(
      Ticket(
        id: 'teimosinha-1',
        title: 'Bilhete Teimosinha B',
        startContest: 3100,
        contestCount: 3,
        games: [
          TicketGame(id: 'g2', numbers: [7, 8, 9, 10, 11, 12]),
        ],
        amountPaid: 18.0,
        createdAt: DateTime.utc(2026, 1, 2),
      ),
    );
    await ticketRepository.saveTicket(
      Ticket(
        id: 'bolao-1',
        title: 'Bilhete Bolão C',
        startContest: 3101,
        contestCount: 1,
        games: [
          TicketGame(id: 'g3', numbers: [13, 14, 15, 16, 17, 18]),
        ],
        isBolao: true,
        totalShares: 4,
        myShares: 1,
        amountPaid: 6.0,
        createdAt: DateTime.utc(2026, 1, 3),
      ),
    );

    await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
    await tester.pumpAndSettle();

    expect(find.text('Bilhete Avulso A'), findsOneWidget);
    expect(find.text('Bilhete Teimosinha B'), findsOneWidget);
    expect(find.text('Bilhete Bolão C'), findsOneWidget);
    expect(find.text('Concurso #3100–#3102 • 1 jogo'), findsOneWidget);
    expect(find.text('Bolão 1/4 cotas'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Avulso'));
    await tester.pumpAndSettle();
    expect(find.text('Bilhete Avulso A'), findsOneWidget);
    expect(find.text('Bilhete Teimosinha B'), findsNothing);
    expect(find.text('Bilhete Bolão C'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Teimosinha'));
    await tester.pumpAndSettle();
    expect(find.text('Bilhete Avulso A'), findsNothing);
    expect(find.text('Bilhete Teimosinha B'), findsOneWidget);
    expect(find.text('Bilhete Bolão C'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Bolão'));
    await tester.pumpAndSettle();
    expect(find.text('Bilhete Avulso A'), findsNothing);
    expect(find.text('Bilhete Teimosinha B'), findsNothing);
    expect(find.text('Bilhete Bolão C'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Todos'));
    await tester.pumpAndSettle();
    expect(find.text('Bilhete Avulso A'), findsOneWidget);
    expect(find.text('Bilhete Teimosinha B'), findsOneWidget);
    expect(find.text('Bilhete Bolão C'), findsOneWidget);
  });

  testWidgets('cadastra bilhete via VolanteGrid e persiste no repositório', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
    await tester.pumpAndSettle();

    expect(find.text('Novo Bilhete'), findsOneWidget);
    await tester.tap(find.text('Novo Bilhete'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título (opcional)'),
      'Meu Jogo Volante',
    );

    for (final number in const ['01', '05', '12', '23', '34', '45']) {
      final ballFinder = find.descendant(
        of: find.byType(VolanteGrid),
        matching: find.text(number),
      );
      await tester.ensureVisible(ballFinder);
      await tester.pumpAndSettle();
      await tester.tap(ballFinder);
      await tester.pump();
    }

    final addGameButton = find.text('Adicionar jogo');
    await tester.ensureVisible(addGameButton);
    await tester.pumpAndSettle();
    await tester.tap(addGameButton);
    await tester.pumpAndSettle();

    expect(find.text('Jogos do bilhete (1)'), findsOneWidget);
    expect(find.text('01 - 05 - 12 - 23 - 34 - 45'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Meu Jogo Volante'), findsOneWidget);
    final saved = await ticketRepository.getAllTickets();
    expect(saved.length, 1);
    expect(saved.first.games.first.numbers, [1, 5, 12, 23, 34, 45]);
    expect(saved.first.amountPaid, 6.0);
  });

  testWidgets(
    'entrada rápida valida linha a linha, destaca erro e adiciona apenas jogos válidos',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      expect(find.text('Novo Bilhete'), findsOneWidget);
      await tester.tap(find.text('Novo Bilhete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entrada Rápida'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField).last,
        '01 02 03 04 05 06\n10 20 30\nJogo B: 11, 22, 33, 44, 55, 60',
      );
      await tester.pumpAndSettle();

      expect(find.text('Erros encontrados (1)'), findsOneWidget);
      expect(find.textContaining('Linha 2:'), findsOneWidget);
      expect(find.text('Adicionar jogos válidos (2)'), findsOneWidget);

      final addValidButton = find.text('Adicionar jogos válidos (2)');
      await tester.ensureVisible(addValidButton);
      await tester.tap(addValidButton);
      await tester.pumpAndSettle();

      expect(find.text('Jogos do bilhete (2)'), findsOneWidget);
      expect(find.text('01 - 02 - 03 - 04 - 05 - 06'), findsOneWidget);
      expect(find.text('11 - 22 - 33 - 44 - 55 - 60'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      final saved = await ticketRepository.getAllTickets();
      expect(saved.length, 1);
      expect(saved.first.games.length, 2);
      expect(saved.first.games[1].label, 'Jogo B');
      expect(saved.first.amountPaid, 12.0);
    },
  );

  testWidgets(
    'detalhe exibe conferência concurso a concurso, prêmio combinatório e cota de bolão',
    (tester) async {
      // Aposta de 7 dezenas com 5 acertos no concurso 3100:
      // C(5,5)*C(2,1) = 2 Quinas, C(5,4)*C(2,2) = 5 Quadras.
      final draw3100 = DrawResult(
        contestNumber: 3100,
        numbers: [1, 2, 3, 4, 5, 50],
        source: DrawSource.manual,
        drawDate: DateTime(2026, 5, 10),
        quinaPrize: 10000.0,
        quadraPrize: 1000.0,
      );
      // Concurso 3101 com acerto de Quadra, mas sem rateio oficial informado.
      final draw3101 = DrawResult.manualProvisional(
        contestNumber: 3101,
        numbers: [1, 2, 3, 4, 40, 41],
      );
      // Concurso 3102 ainda sem sorteio cadastrado.

      await drawRepository.saveManualDraw(draw3100);
      await drawRepository.saveManualDraw(draw3101);

      final ticket = Ticket(
        id: 'combo-bolao',
        title: 'Bolão Combinatório',
        startContest: 3100,
        contestCount: 3,
        games: [
          TicketGame(
            id: 'g-7',
            numbers: [1, 2, 3, 4, 5, 6, 7],
            label: 'Jogo 7 dezenas',
          ),
        ],
        isBolao: true,
        totalShares: 5,
        myShares: 2,
        amountPaid: 50.4,
        createdAt: DateTime.utc(2026, 5, 9),
      );
      await ticketRepository.saveTicket(ticket);

      await tester.pumpWidget(
        buildApp(
          TicketDetailView(
            viewModel: viewModel,
            ticketId: ticket.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Concurso 3100: 2 Quinas, 5 Quadras = 2*10000 + 5*1000 = R$ 25.000,00 bruto
      // Minha cota (2/5) = R$ 10.000,00
      expect(find.text('Concurso #3100'), findsOneWidget);
      expect(find.text('2 Quinas, 5 Quadras'), findsWidgets);
      expect(
        find.text(
          'Prêmio bruto: ${BrlFormatter.formatCurrency(25000.0)}',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Sua cota (2/5): ${BrlFormatter.formatCurrency(10000.0)}',
        ),
        findsOneWidget,
      );

      // Verifica que as bolinhas acertadas no jogo usam BallState.matched.
      final matchedBalls = tester
          .widgetList<NumberBall>(find.byType(NumberBall))
          .where((ball) => ball.state == BallState.matched)
          .map((ball) => ball.number)
          .toList();
      expect(matchedBalls, containsAll([1, 2, 3, 4, 5]));

      // Rola para ver os concursos 3101 e 3102.
      await tester.scrollUntilVisible(
        find.text('Concurso #3101'),
        300,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Rateio pendente'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Concurso #3102'),
        300,
      );
      await tester.pumpAndSettle();
      expect(find.text('Aguardando sorteio'), findsOneWidget);
    },
  );

  testWidgets(
    'em tela estreita (320x640) exibe chips de filtro em Wrap sem corte horizontal',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      final wrapFinder = find.ancestor(
        of: find.widgetWithText(ChoiceChip, 'Todos'),
        matching: find.byType(Wrap),
      );
      expect(wrapFinder, findsOneWidget);

      for (final label in const ['Todos', 'Avulso', 'Teimosinha', 'Bolão']) {
        final chipFinder = find.descendant(
          of: wrapFinder,
          matching: find.widgetWithText(ChoiceChip, label),
        );
        expect(chipFinder, findsOneWidget);
        expect(tester.getRect(chipFinder).right, lessThanOrEqualTo(320));
      }

      final modalityFilterFinder = find.byKey(
        const Key('tickets_lottery_filter'),
      );
      expect(modalityFilterFinder, findsOneWidget);
      for (final label in const [
        'Todas',
        'Mega-Sena',
        'Lotofácil',
        'Quina',
        'Lotomania',
        'Dupla Sena',
      ]) {
        final chipFinder = find.descendant(
          of: modalityFilterFinder,
          matching: find.widgetWithText(ChoiceChip, label),
        );
        expect(chipFinder, findsOneWidget);
        expect(tester.getRect(chipFinder).right, lessThanOrEqualTo(320));
      }

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketFormDialog importa jogos de .txt/.csv via FilePickerService injetado sem picker nativo',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeFilePicker = _FakeFilePickerService(
        pickedContent:
            '01 05 12 23 34 45\nJogo CSV: 02, 04, 06, 08, 10, 12',
      );

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TicketFormDialog.show(
                  context,
                  viewModel: viewModel,
                  filePickerService: fakeFilePicker,
                ),
                child: const Text('Abrir diálogo'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir diálogo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entrada Rápida'));
      await tester.pumpAndSettle();

      final importButton = find.text('Importar .txt/.csv');
      await tester.ensureVisible(importButton);
      await tester.tap(importButton);
      await tester.pumpAndSettle();

      expect(fakeFilePicker.pickCallCount, 1);
      expect(fakeFilePicker.lastDialogTitle, 'Importar jogos (.txt/.csv)');
      expect(fakeFilePicker.lastAllowedExtensions, ['txt', 'csv']);
      expect(fakeFilePicker.lastAllowMalformed, isTrue);
      expect(find.text('Adicionar jogos válidos (2)'), findsOneWidget);

      final addValidButton = find.text('Adicionar jogos válidos (2)');
      await tester.ensureVisible(addValidButton);
      await tester.tap(addValidButton);
      await tester.pumpAndSettle();

      expect(find.text('Jogos do bilhete (2)'), findsOneWidget);
      expect(find.text('01 - 05 - 12 - 23 - 34 - 45'), findsOneWidget);
      expect(find.text('02 - 04 - 06 - 08 - 10 - 12'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(TicketFormDialog), findsNothing);
      final saved = await ticketRepository.getAllTickets();
      expect(saved.length, 1);
      expect(saved.first.games.length, 2);
      expect(saved.first.games[0].numbers, [1, 5, 12, 23, 34, 45]);
      expect(saved.first.games[1].label, 'Jogo CSV');
      expect(saved.first.games[1].numbers, [2, 4, 6, 8, 10, 12]);
    },
  );

  testWidgets(
    'TicketFormDialog resolve FilePickerService via Provider e trata cancelamento',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeFilePicker = _FakeFilePickerService(pickedContent: null);

      await tester.pumpWidget(
        Provider<FilePickerService>.value(
          value: fakeFilePicker,
          child: buildApp(TicketsView(viewModel: viewModel)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Novo Bilhete'), findsOneWidget);
      await tester.tap(find.text('Novo Bilhete'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entrada Rápida'));
      await tester.pumpAndSettle();

      final importButton = find.text('Importar .txt/.csv');
      await tester.ensureVisible(importButton);
      await tester.tap(importButton);
      await tester.pumpAndSettle();

      expect(fakeFilePicker.pickCallCount, 1);
      expect(fakeFilePicker.lastDialogTitle, 'Importar jogos (.txt/.csv)');
      expect(fakeFilePicker.lastAllowMalformed, isTrue);
      expect(find.text('Nenhum jogo adicionado ainda.'), findsOneWidget);
      expect(find.textContaining('Erro ao importar arquivo'), findsNothing);
    },
  );

  testWidgets(
    'TicketFormDialog exibe mensagem de erro quando pickTextFile lança exceção',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeFilePicker = _FakeFilePickerService(
        errorToThrow: Exception('Falha de leitura simulada'),
      );

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TicketFormDialog.show(
                  context,
                  viewModel: viewModel,
                  filePickerService: fakeFilePicker,
                ),
                child: const Text('Abrir diálogo'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir diálogo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Entrada Rápida'));
      await tester.pumpAndSettle();

      final importButton = find.text('Importar .txt/.csv');
      await tester.ensureVisible(importButton);
      await tester.tap(importButton);
      await tester.pumpAndSettle();

      expect(fakeFilePicker.pickCallCount, 1);
      expect(
        find.textContaining(
          'Erro ao importar arquivo: Exception: Falha de leitura simulada',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'TicketFormDialog atualiza custo teórico e valor pago imediatamente ao trocar preset de Teimosinha',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      expect(find.text('Novo Bilhete'), findsOneWidget);
      await tester.tap(find.text('Novo Bilhete'));
      await tester.pumpAndSettle();

      for (final number in const ['01', '05', '12', '23', '34', '45']) {
        final ballFinder = find.descendant(
          of: find.byType(VolanteGrid),
          matching: find.text(number),
        );
        await tester.ensureVisible(ballFinder);
        await tester.tap(ballFinder);
        await tester.pump();
      }

      final addGameButton = find.text('Adicionar jogo');
      await tester.ensureVisible(addGameButton);
      await tester.tap(addGameButton);
      await tester.pumpAndSettle();

      final amountFieldFinder = find.widgetWithText(
        TextFormField,
        'Valor pago (R\$)',
      );
      expect(
        find.text('Custo teórico: ${BrlFormatter.formatCurrency(6.0)}'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(amountFieldFinder).controller?.text,
        '6,00',
      );

      final chip6 = find.widgetWithText(ChoiceChip, '6');
      await tester.ensureVisible(chip6);
      await tester.tap(chip6);
      await tester.pumpAndSettle();

      expect(
        find.text('Custo teórico: ${BrlFormatter.formatCurrency(36.0)}'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(amountFieldFinder).controller?.text,
        '36,00',
      );

      final chip1 = find.widgetWithText(ChoiceChip, '1 (Avulso)');
      await tester.ensureVisible(chip1);
      await tester.tap(chip1);
      await tester.pumpAndSettle();

      expect(
        find.text('Custo teórico: ${BrlFormatter.formatCurrency(6.0)}'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(amountFieldFinder).controller?.text,
        '6,00',
      );
    },
  );

  testWidgets(
    'TicketsView mantém exatamente 1 botão Novo Bilhete em desktop e mobile',
    (tester) async {
      // Estado vazio em desktop (>= 600px)
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);

      // Estado vazio em mobile (< 600px)
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);

      // Com bilhete cadastrado: desktop usa botão no PageHeader, mobile usa FAB
      await ticketRepository.saveTicket(
        Ticket(
          id: 'single-responsive',
          title: 'Bilhete Responsivo',
          startContest: 3100,
          contestCount: 1,
          games: [
            TicketGame(id: 'g-resp', numbers: [1, 2, 3, 4, 5, 6]),
          ],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      tester.view.physicalSize = const Size(1000, 800);
      await tester.pumpAndSettle();
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(
        find.widgetWithText(FloatingActionButton, 'Novo Bilhete'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketDetailView e TicketFormDialog renderizam em 320x640 sem overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await drawRepository.saveManualDraw(
        DrawResult(
          contestNumber: 3100,
          numbers: [1, 2, 3, 4, 5, 50],
          source: DrawSource.manual,
          drawDate: DateTime(2026, 5, 10),
          quadraPrize: 1000.0,
        ),
      );
      final ticket = Ticket(
        id: 'mobile-detail',
        title: 'Bilhete Estreito',
        startContest: 3100,
        contestCount: 2,
        games: [
          TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 10, 11]),
        ],
        isBolao: true,
        totalShares: 4,
        myShares: 1,
        amountPaid: 12.0,
        notes: 'Conferência em tela 320x640',
        createdAt: DateTime.utc(2026, 5, 9),
      );
      await ticketRepository.saveTicket(ticket);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: TicketDetailView(
            viewModel: viewModel,
            ticketId: ticket.id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Concurso #3100'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Editar'));
      await tester.pumpAndSettle();
      expect(find.byType(TicketFormDialog), findsOneWidget);
      expect(tester.takeException(), isNull);

      final bulkTab = find.text('Entrada Rápida');
      await tester.ensureVisible(bulkTab);
      await tester.pumpAndSettle();
      await tester.tap(bulkTab);
      await tester.pumpAndSettle();
      expect(find.text('Importar .txt/.csv'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketsView com filtro sem resultados mantém Mostrar todos e 1 único Novo Bilhete em desktop e mobile',
    (tester) async {
      await ticketRepository.saveTicket(
        Ticket(
          id: 'only-single',
          title: 'Bilhete Avulso Único',
          startContest: 3100,
          contestCount: 1,
          games: [
            TicketGame(id: 'g-single', numbers: [1, 2, 3, 4, 5, 6]),
          ],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      // Desktop (>= 600px)
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Bolão'));
      await tester.pumpAndSettle();

      expect(find.text('Nenhum bilhete para este filtro'), findsOneWidget);
      expect(find.text('Mostrar todos'), findsOneWidget);
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);

      // Mobile (< 600px)
      tester.view.physicalSize = const Size(320, 640);
      await tester.pumpAndSettle();

      expect(find.text('Nenhum bilhete para este filtro'), findsOneWidget);
      expect(find.text('Mostrar todos'), findsOneWidget);
      expect(find.text('Novo Bilhete'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Mostrar todos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mostrar todos'));
      await tester.pumpAndSettle();
      expect(find.text('Bilhete Avulso Único'), findsOneWidget);
      expect(
        find.widgetWithText(FloatingActionButton, 'Novo Bilhete'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketDetailView exibe estado Sem prêmio quando concurso não tem acertos premiados',
    (tester) async {
      await drawRepository.saveManualDraw(
        DrawResult(
          contestNumber: 3200,
          numbers: [10, 20, 30, 40, 50, 60],
          source: DrawSource.api,
          drawDate: DateTime(2026, 6, 1),
        ),
      );
      final ticket = Ticket(
        id: 'lost-ticket',
        title: 'Bilhete Sem Prêmio',
        startContest: 3200,
        contestCount: 1,
        games: [
          TicketGame(id: 'g-lost', numbers: [1, 2, 3, 4, 5, 6]),
        ],
        amountPaid: 6.0,
        createdAt: DateTime.utc(2026, 6, 1),
      );
      await ticketRepository.saveTicket(ticket);

      await tester.pumpWidget(
        buildApp(
          TicketDetailView(
            viewModel: viewModel,
            ticketId: ticket.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Concurso #3200'), findsOneWidget);
      expect(find.text('Sem prêmio'), findsOneWidget);
      expect(find.text('Sem prêmio neste concurso.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketFormDialog exibe AppBanner de erros de parse e lista vazia em 320x640 sem overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TicketFormDialog.show(
                  context,
                  viewModel: viewModel,
                ),
                child: const Text('Abrir diálogo'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir diálogo'));
      await tester.pumpAndSettle();

      // Tenta salvar sem jogos para exibir _gamesError em AppBanner
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      final gamesErrorFinder = find.text('Adicione ao menos um jogo ao bilhete.');
      await tester.ensureVisible(gamesErrorFinder);
      await tester.pumpAndSettle();
      expect(gamesErrorFinder, findsOneWidget);
      expect(tester.takeException(), isNull);

      // Alterna para Entrada Rápida e digita linha válida + inválida
      final bulkTab = find.text('Entrada Rápida');
      await tester.ensureVisible(bulkTab);
      await tester.pumpAndSettle();
      await tester.tap(bulkTab);
      await tester.pumpAndSettle();

      final bulkField = find.byType(TextField).last;
      await tester.ensureVisible(bulkField);
      await tester.enterText(bulkField, '01 02 03 04 05 06\n10 20');
      await tester.pumpAndSettle();

      final parseErrorHeader = find.text('Erros encontrados (1)');
      await tester.ensureVisible(parseErrorHeader);
      await tester.pumpAndSettle();
      expect(parseErrorHeader, findsOneWidget);
      expect(find.textContaining('Linha 2:'), findsOneWidget);
      expect(find.text('Adicionar jogos válidos (1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TicketsView filtra por modalidade, exibe badge e TicketFormDialog cria bilhete Lotofácil com presets e preço da modalidade',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await ticketRepository.saveTicket(
        Ticket(
          id: 'mega-t1',
          gameType: LotteryGameType.megaSena,
          title: 'Bilhete Mega',
          startContest: 2850,
          games: [
            TicketGame(
              id: 'gm1',
              gameType: LotteryGameType.megaSena,
              numbers: const [1, 2, 3, 4, 5, 6],
            ),
          ],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );
      await ticketRepository.saveTicket(
        Ticket(
          id: 'quina-t1',
          gameType: LotteryGameType.quina,
          title: 'Bilhete Quina',
          startContest: 6500,
          games: [
            TicketGame(
              id: 'gq1',
              gameType: LotteryGameType.quina,
              numbers: const [1, 2, 3, 4, 5],
            ),
          ],
          amountPaid: 3.0,
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      );

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      expect(find.text('Bilhete Mega'), findsOneWidget);
      expect(find.text('Bilhete Quina'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Card),
          matching: find.byType(LotteryModalityBadge),
        ),
        findsNWidgets(2),
      );

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('tickets_lottery_filter')),
          matching: find.text('Quina'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bilhete Mega'), findsNothing);
      expect(find.text('Bilhete Quina'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('tickets_lottery_filter')),
          matching: find.text('Todas'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bilhete Mega'), findsOneWidget);
      expect(find.text('Bilhete Quina'), findsOneWidget);

      await tester.tap(find.text('Novo Bilhete'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('ticket_form_lottery_filter')),
          matching: find.text('Lotofácil'),
        ),
      );
      await tester.pumpAndSettle();

      // Teimosinha dinâmica da Lotofácil inclui 18 e 24 (Mega-Sena não possui).
      expect(find.widgetWithText(ChoiceChip, '24'), findsOneWidget);
      expect(find.text('25'), findsOneWidget);
      expect(find.text('26'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Título (opcional)'),
        'Bilhete Lotofácil Novo',
      );
      await tester.tap(find.text('Entrada Rápida'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        '01 02 03 04 05 06 07 08 09 10 11 12 13 14 15',
      );
      await tester.pumpAndSettle();

      final addValidBtn = find.text('Adicionar jogos válidos (1)');
      await tester.ensureVisible(addValidBtn);
      await tester.tap(addValidBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Custo teórico: ${BrlFormatter.formatCurrency(3.5)}'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      final saved = await ticketRepository.getAllTickets();
      final loto = saved.firstWhere((t) => t.title == 'Bilhete Lotofácil Novo');
      expect(loto.gameType, LotteryGameType.lotofacil);
      expect(loto.amountPaid, 3.5);
    },
  );

  testWidgets(
    'TicketDetailView exibe badge, 2º sorteio da Dupla Sena e contadores dinâmicos com countsByHit',
    (tester) async {
      final duplaDraw = DrawResult(
        contestNumber: 2800,
        gameType: LotteryGameType.duplaSena,
        numbers: const [1, 2, 3, 4, 40, 50],
        secondaryNumbers: const [1, 2, 3, 4, 5, 6],
        source: DrawSource.api,
        drawDate: DateTime(2026, 6, 10),
        prizeTiers: const [
          PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 500000.0),
          PrizeTierResult(tier: 3, hitCount: 4, label: 'Quadra', prize: 150.0),
        ],
        secondaryPrizeTiers: const [
          PrizeTierResult(tier: 1, hitCount: 6, label: 'Sena', prize: 100000.0),
        ],
      );
      await drawRepository.saveManualDraw(duplaDraw);

      final ticket = Ticket(
        id: 'dupla-detail',
        gameType: LotteryGameType.duplaSena,
        title: 'Dupla Premiada',
        startContest: 2800,
        games: [
          TicketGame(
            id: 'gd-1',
            gameType: LotteryGameType.duplaSena,
            numbers: const [1, 2, 3, 4, 5, 6],
          ),
        ],
        amountPaid: 3.0,
        createdAt: DateTime.utc(2026, 6, 9),
      );
      await ticketRepository.saveTicket(ticket);

      await tester.pumpWidget(
        buildApp(
          TicketDetailView(
            viewModel: viewModel,
            ticketId: ticket.id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dupla Sena'), findsOneWidget);
      expect(find.text('1º sorteio'), findsOneWidget);
      expect(find.text('2º sorteio'), findsOneWidget);
      expect(find.text('1º: 4 · 2º: 6'), findsOneWidget);
      expect(find.textContaining('Acertos 2º sorteio:'), findsOneWidget);
      expect(find.text('1x Sena, 1x Quadra'), findsWidgets);
    },
  );

  testWidgets(
    'TicketsView Mostrar todos reseta filtro de tipo e filtro de modalidade combinados',
    (tester) async {
      await ticketRepository.saveTicket(
        Ticket(
          id: 'mega-single',
          gameType: LotteryGameType.megaSena,
          title: 'Mega Avulso',
          startContest: 2850,
          games: [
            TicketGame(
              id: 'gms1',
              gameType: LotteryGameType.megaSena,
              numbers: const [1, 2, 3, 4, 5, 6],
            ),
          ],
          amountPaid: 6.0,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      await tester.pumpWidget(buildApp(TicketsView(viewModel: viewModel)));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Bolão'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('tickets_lottery_filter')),
          matching: find.text('Lotofácil'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nenhum bilhete para este filtro'), findsOneWidget);
      expect(viewModel.activeFilter, TicketFilter.bolao);
      expect(viewModel.activeGameTypeFilter, LotteryGameType.lotofacil);

      await tester.tap(find.text('Mostrar todos'));
      await tester.pumpAndSettle();

      expect(viewModel.activeFilter, TicketFilter.all);
      expect(viewModel.activeGameTypeFilter, isNull);
      expect(find.text('Mega Avulso'), findsOneWidget);
    },
  );

  testWidgets(
    'TicketFormDialog limpa jogos e reseta valor manual ao trocar de modalidade na criação',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildApp(
          Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TicketFormDialog.show(
                  context,
                  viewModel: viewModel,
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      for (final number in const ['01', '02', '03', '04', '05', '06']) {
        final ballFinder = find.descendant(
          of: find.byType(VolanteGrid),
          matching: find.text(number),
        );
        await tester.ensureVisible(ballFinder);
        await tester.tap(ballFinder);
        await tester.pump();
      }
      await tester.ensureVisible(find.text('Adicionar jogo'));
      await tester.tap(find.text('Adicionar jogo'));
      await tester.pumpAndSettle();
      expect(find.text('Jogos do bilhete (1)'), findsOneWidget);

      final amountFieldFinder = find.widgetWithText(
        TextFormField,
        'Valor pago (R\$)',
      );
      await tester.enterText(amountFieldFinder, '99,50');
      await tester.pumpAndSettle();
      expect(find.text('Usar teórico'), findsOneWidget);

      // Troca para Quina -> limpa jogos, reseta contestCount e amountPaidManuallyEdited.
      final quinaChip = find.descendant(
        of: find.byKey(const Key('ticket_form_lottery_filter')),
        matching: find.text('Quina'),
      );
      await tester.ensureVisible(quinaChip);
      await tester.tap(quinaChip);
      await tester.pumpAndSettle();

      expect(find.text('Jogos do bilhete (0)'), findsOneWidget);
      expect(find.text('Nenhum jogo adicionado ainda.'), findsOneWidget);
      expect(find.text('Usar teórico'), findsNothing);
      expect(
        tester.widget<TextFormField>(amountFieldFinder).controller?.text,
        '0,00',
      );

      // Adiciona um jogo Quina -> valor pago volta a acompanhar automaticamente (R$ 3,00).
      for (final number in const ['01', '02', '03', '04', '05']) {
        final ballFinder = find.descendant(
          of: find.byType(VolanteGrid),
          matching: find.text(number),
        );
        await tester.ensureVisible(ballFinder);
        await tester.tap(ballFinder);
        await tester.pump();
      }
      await tester.ensureVisible(find.text('Adicionar jogo'));
      await tester.tap(find.text('Adicionar jogo'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextFormField>(amountFieldFinder).controller?.text,
        '3,00',
      );
      expect(tester.takeException(), isNull);
    },
  );
}

