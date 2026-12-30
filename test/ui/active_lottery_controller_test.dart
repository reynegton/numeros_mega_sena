import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/data/database/app_database.dart';
import 'package:mega_sena_conferencia/data/repositories/settings_repository.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/ui/core/state/active_lottery_controller.dart';

class _ControlledSettingsRepository extends SettingsRepository {
  _ControlledSettingsRepository(
    super.db, {
    required this.activeLotteryController,
    this.setCompleter,
    this.throwOnSet = false,
    this.onSetActiveLottery,
  });

  final StreamController<LotteryGameType> activeLotteryController;
  final Completer<void>? setCompleter;
  bool throwOnSet;
  final Future<void> Function(LotteryGameType gameType)? onSetActiveLottery;
  int setCalls = 0;

  @override
  Stream<LotteryGameType> watchActiveLottery() =>
      activeLotteryController.stream;

  @override
  Future<void> setActiveLottery(LotteryGameType gameType) async {
    setCalls++;
    if (onSetActiveLottery != null) {
      await onSetActiveLottery!(gameType);
      return;
    }
    if (setCompleter != null && !setCompleter!.isCompleted) {
      await setCompleter!.future;
    }
    if (throwOnSet) {
      throw StateError('erro simulado ao persistir modalidade');
    }
    await super.setActiveLottery(gameType);
  }
}

Future<void> _pumpEventQueue() => Future<void>.delayed(Duration.zero);

void main() {
  late AppDatabase db;
  late SettingsRepository settingsRepository;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    settingsRepository = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('ActiveLotteryController', () {
    test(
      'inicia em megaSena, observa watchActiveLottery e persiste alterações',
      () async {
        final controller = ActiveLotteryController(
          settingsRepository: settingsRepository,
        );
        addTearDown(controller.dispose);

        expect(controller.activeGameType, LotteryGameType.megaSena);
        expect(controller.errorMessage, isNull);

        await _pumpEventQueue();
        expect(controller.activeGameType, LotteryGameType.megaSena);

        await controller.setActiveLottery(LotteryGameType.lotofacil);
        expect(controller.activeGameType, LotteryGameType.lotofacil);
        expect(
          await settingsRepository.getActiveLottery(),
          LotteryGameType.lotofacil,
        );

        // Alteração externa no repositório reflete no controller
        await settingsRepository.setActiveLottery(LotteryGameType.quina);
        await _pumpEventQueue();
        expect(controller.activeGameType, LotteryGameType.quina);
      },
    );

    test(
      'carrega modalidade previamente persistida no banco via watchActiveLottery',
      () async {
        await settingsRepository.setActiveLottery(LotteryGameType.duplaSena);

        final controller = ActiveLotteryController(
          settingsRepository: settingsRepository,
        );
        addTearDown(controller.dispose);

        await _pumpEventQueue();
        expect(controller.activeGameType, LotteryGameType.duplaSena);
      },
    );

    test(
      'aplica atualização otimista imediatamente antes de concluir a persistência',
      () async {
        final streamController = StreamController<LotteryGameType>();
        final setCompleter = Completer<void>();
        addTearDown(streamController.close);

        final controlledRepo = _ControlledSettingsRepository(
          db,
          activeLotteryController: streamController,
          setCompleter: setCompleter,
        );
        final controller = ActiveLotteryController(
          settingsRepository: controlledRepo,
        );
        addTearDown(controller.dispose);

        final observedStates = <LotteryGameType>[];
        controller.addListener(() {
          observedStates.add(controller.activeGameType);
        });

        final pending = controller.setActiveLottery(LotteryGameType.lotomania);

        // Atualização otimista ocorre antes do Completer ser concluído
        expect(controller.activeGameType, LotteryGameType.lotomania);
        expect(observedStates, [LotteryGameType.lotomania]);
        expect(controlledRepo.setCalls, 1);

        // Chamada repetida para a mesma modalidade não dispara nova escrita
        await controller.setActiveLottery(LotteryGameType.lotomania);
        expect(controlledRepo.setCalls, 1);

        setCompleter.complete();
        await pending;

        expect(controller.activeGameType, LotteryGameType.lotomania);
        expect(controller.errorMessage, isNull);
        expect(
          await settingsRepository.getActiveLottery(),
          LotteryGameType.lotomania,
        );
      },
    );

    test(
      'faz rollback e registra errorMessage quando persistência falha',
      () async {
        final streamController = StreamController<LotteryGameType>();
        final setCompleter = Completer<void>();
        addTearDown(streamController.close);

        final controlledRepo = _ControlledSettingsRepository(
          db,
          activeLotteryController: streamController,
          setCompleter: setCompleter,
          throwOnSet: true,
        );
        final controller = ActiveLotteryController(
          settingsRepository: controlledRepo,
        );
        addTearDown(controller.dispose);

        final observedStates = <LotteryGameType>[];
        controller.addListener(() {
          observedStates.add(controller.activeGameType);
        });

        final pending = controller.setActiveLottery(LotteryGameType.quina);

        // Otimista: mudou para quina antes da falha
        expect(controller.activeGameType, LotteryGameType.quina);
        expect(observedStates, [LotteryGameType.quina]);

        setCompleter.complete();
        await pending;

        // Rollback para megaSena após falha
        expect(controller.activeGameType, LotteryGameType.megaSena);
        expect(
          observedStates,
          [LotteryGameType.quina, LotteryGameType.megaSena],
        );
        expect(
          controller.errorMessage,
          contains('Erro ao salvar modalidade ativa:'),
        );

        controller.clearError();
        expect(controller.errorMessage, isNull);
      },
    );

    test(
      'falha dupla concorrente em duas chamadas setActiveLottery seguidas faz rollback para _persistedGameType',
      () async {
        final streamController = StreamController<LotteryGameType>();
        addTearDown(streamController.close);

        final firstCompleter = Completer<void>();
        final secondCompleter = Completer<void>();

        final controlledRepo = _ControlledSettingsRepository(
          db,
          activeLotteryController: streamController,
          onSetActiveLottery: (gameType) async {
            if (gameType == LotteryGameType.lotofacil) {
              await firstCompleter.future;
              throw StateError('falha na primeira chamada');
            }
            if (gameType == LotteryGameType.quina) {
              await secondCompleter.future;
              throw StateError('falha na segunda chamada');
            }
            await settingsRepository.setActiveLottery(gameType);
          },
        );

        final controller = ActiveLotteryController(
          settingsRepository: controlledRepo,
        );
        addTearDown(controller.dispose);

        // Persiste duplasena primeiro para garantir que rollback não volta apenas ao default fixo megaSena
        await controller.setActiveLottery(LotteryGameType.duplaSena);
        expect(controller.activeGameType, LotteryGameType.duplaSena);

        // Duas chamadas concorrentes que falham em sequência
        final call1 = controller.setActiveLottery(LotteryGameType.lotofacil);
        expect(controller.activeGameType, LotteryGameType.lotofacil);

        final call2 = controller.setActiveLottery(LotteryGameType.quina);
        expect(controller.activeGameType, LotteryGameType.quina);

        // Primeira falha não deve sobrescrever o estado otimista mais recente nem setar erro obsoleto
        firstCompleter.complete();
        await call1;
        expect(controller.activeGameType, LotteryGameType.quina);
        expect(controller.errorMessage, isNull);

        // Segunda falha (mais recente) deve fazer rollback para _persistedGameType (duplaSena), não lotofacil!
        secondCompleter.complete();
        await call2;
        expect(controller.activeGameType, LotteryGameType.duplaSena);
        expect(
          controller.errorMessage,
          contains('falha na segunda chamada'),
        );
      },
    );

    test(
      'captura erro do stream watchActiveLottery em errorMessage',
      () async {
        final streamController = StreamController<LotteryGameType>();
        addTearDown(streamController.close);

        final controlledRepo = _ControlledSettingsRepository(
          db,
          activeLotteryController: streamController,
        );
        final controller = ActiveLotteryController(
          settingsRepository: controlledRepo,
        );
        addTearDown(controller.dispose);

        streamController.addError(Exception('falha stream'));
        await _pumpEventQueue();

        expect(
          controller.errorMessage,
          contains('Erro ao observar modalidade ativa:'),
        );
      },
    );

    test(
      'dispose cancela assinatura (hasListener == false) e evita notificações após descarte',
      () async {
        final streamController = StreamController<LotteryGameType>();
        addTearDown(streamController.close);

        final controlledRepo = _ControlledSettingsRepository(
          db,
          activeLotteryController: streamController,
        );
        final controller = ActiveLotteryController(
          settingsRepository: controlledRepo,
        );

        var notifications = 0;
        controller.addListener(() => notifications++);

        expect(streamController.hasListener, isTrue);

        streamController.add(LotteryGameType.lotofacil);
        await _pumpEventQueue();
        expect(controller.activeGameType, LotteryGameType.lotofacil);
        final countBeforeDispose = notifications;

        controller.dispose();

        expect(streamController.hasListener, isFalse);

        streamController.add(LotteryGameType.quina);
        await _pumpEventQueue();

        expect(notifications, countBeforeDispose);
        expect(controller.activeGameType, LotteryGameType.lotofacil);
      },
    );
  });
}
