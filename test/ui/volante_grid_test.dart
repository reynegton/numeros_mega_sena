import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mega_sena_conferencia/domain/models/lottery_game_type.dart';
import 'package:mega_sena_conferencia/ui/core/formatters/brl_formatter.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_tokens.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/volante_grid.dart';

void main() {
  Widget buildSubject({
    required Set<int> selected,
    required ValueChanged<List<int>> onChanged,
    LotteryGameType gameType = LotteryGameType.megaSena,
    int? minSelection = 6,
    int? maxSelection = 20,
    bool showActions = true,
    String? title,
  }) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: VolanteGrid(
            gameType: gameType,
            selectedNumbers: selected,
            minSelection: minSelection,
            maxSelection: maxSelection,
            onChanged: onChanged,
            showActions: showActions,
            title: title,
          ),
        ),
      ),
    );
  }

  testWidgets('renderiza todas as 60 dezenas de 01 a 60', (tester) async {
    await tester.pumpWidget(
      buildSubject(selected: const {}, onChanged: (_) {}),
    );

    for (var n = 1; n <= 60; n++) {
      expect(find.text(BrlFormatter.formatBall(n)), findsOneWidget);
    }
  });

  testWidgets('seleciona e desseleciona dezenas emitindo lista ordenada', (
    tester,
  ) async {
    var current = <int>[];

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return buildSubject(
            selected: current.toSet(),
            onChanged: (next) => setState(() => current = next),
          );
        },
      ),
    );

    await tester.tap(find.text('45'));
    await tester.pump();
    await tester.tap(find.text('03'));
    await tester.pump();
    await tester.tap(find.text('12'));
    await tester.pump();

    expect(current, [3, 12, 45]);

    await tester.tap(find.text('12'));
    await tester.pump();

    expect(current, [3, 45]);
  });

  testWidgets('respeita maxSelection ao impedir selecionar alem do limite', (
    tester,
  ) async {
    var current = <int>[1, 2, 3, 4, 5, 6];

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return buildSubject(
            selected: current.toSet(),
            minSelection: 6,
            maxSelection: 6,
            onChanged: (next) => setState(() => current = next),
          );
        },
      ),
    );

    await tester.tap(find.text('07'));
    await tester.pump();

    expect(current, [1, 2, 3, 4, 5, 6]);
    expect(find.text('6 / 6 dezenas'), findsOneWidget);
  });

  testWidgets('Limpar esvazia selecao e Surpresinha seleciona minSelection', (
    tester,
  ) async {
    var current = <int>[1, 2, 3, 4, 5, 6, 7];

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          return buildSubject(
            selected: current.toSet(),
            minSelection: 6,
            maxSelection: 20,
            onChanged: (next) => setState(() => current = next),
          );
        },
      ),
    );

    await tester.tap(find.text('Limpar'));
    await tester.pump();

    expect(current, isEmpty);

    await tester.tap(find.text('Surpresinha'));
    await tester.pump();

    expect(current.length, 6);
    expect(current.toSet().length, 6);
    expect(current.every((n) => n >= 1 && n <= 60), isTrue);
    final sorted = List<int>.from(current)..sort();
    expect(current, sorted);
  });

  testWidgets('exibe grade 10x6 em larguras >= 460px', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 500,
              child: VolanteGrid(
                selectedNumbers: const {1, 10, 11},
                onChanged: (_) {},
                title: 'Volante',
              ),
            ),
          ),
        ),
      ),
    );

    final y01 = tester.getCenter(find.text('01')).dy;
    final y10 = tester.getCenter(find.text('10')).dy;
    final y11 = tester.getCenter(find.text('11')).dy;
    final y60 = tester.getCenter(find.text('60')).dy;

    expect(y01, closeTo(y10, 0.1));
    expect(y11, greaterThan(y01));
    expect(y60, greaterThan(y11));
    expect(tester.takeException(), isNull);
  });

  testWidgets('exibe grade 6x10 em largura estreita de 320px sem overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: 288,
              child: VolanteGrid(
                selectedNumbers: const {1, 6, 7},
                onChanged: (_) {},
                title: 'Volante compacto',
              ),
            ),
          ),
        ),
      ),
    );

    final y01 = tester.getCenter(find.text('01')).dy;
    final y06 = tester.getCenter(find.text('06')).dy;
    final y07 = tester.getCenter(find.text('07')).dy;
    final y60 = tester.getCenter(find.text('60')).dy;

    expect(y01, closeTo(y06, 0.1));
    expect(y07, greaterThan(y01));
    expect(y60, greaterThan(y07));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Lotofácil renderiza 01 a 25 em grade 5x5, usa limites padrão e acento roxo',
    (tester) async {
      var current = <int>[1];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SizedBox(
                    width: 500,
                    child: VolanteGrid(
                      gameType: LotteryGameType.lotofacil,
                      selectedNumbers: current.toSet(),
                      onChanged: (next) => setState(() => current = next),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      for (var n = 1; n <= 25; n++) {
        expect(find.text(BrlFormatter.formatBall(n)), findsOneWidget);
      }
      expect(find.text('00'), findsNothing);
      expect(find.text('26'), findsNothing);
      expect(find.text('1 / 20 dezenas'), findsOneWidget);

      final y01 = tester.getCenter(find.text('01')).dy;
      final y05 = tester.getCenter(find.text('05')).dy;
      final y06 = tester.getCenter(find.text('06')).dy;
      final y25 = tester.getCenter(find.text('25')).dy;
      expect(y01, closeTo(y05, 0.1));
      expect(y06, greaterThan(y01));
      expect(y25, greaterThan(y06));

      final selectedCell = tester.widget<AnimatedContainer>(
        find.ancestor(
          of: find.text('01'),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        (selectedCell.decoration! as BoxDecoration).color,
        AppColors.light.accentFor(LotteryGameType.lotofacil).foreground,
      );

      await tester.tap(find.text('Surpresinha'));
      await tester.pump();

      expect(current.length, 15);
      expect(current.toSet().length, 15);
      expect(current.every((n) => n >= 1 && n <= 25), isTrue);
      expect(find.text('15 / 20 dezenas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Quina renderiza 01 a 80 com 10 colunas desktop e 8 colunas em 320px sem overflow',
    (tester) async {
      var current = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SizedBox(
                    width: 500,
                    child: VolanteGrid(
                      gameType: LotteryGameType.quina,
                      selectedNumbers: current.toSet(),
                      onChanged: (next) => setState(() => current = next),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      for (var n = 1; n <= 80; n++) {
        expect(find.text(BrlFormatter.formatBall(n)), findsOneWidget);
      }
      expect(find.text('00'), findsNothing);
      expect(find.text('81'), findsNothing);
      expect(find.text('0 / 15 dezenas'), findsOneWidget);

      expect(
        tester.getCenter(find.text('01')).dy,
        closeTo(tester.getCenter(find.text('10')).dy, 0.1),
      );
      expect(
        tester.getCenter(find.text('11')).dy,
        greaterThan(tester.getCenter(find.text('01')).dy),
      );

      await tester.tap(find.text('Surpresinha'));
      await tester.pump();
      expect(current.length, 5);
      expect(current.toSet().length, 5);
      expect(current.every((n) => n >= 1 && n <= 80), isTrue);

      // Mobile 320px (288px útil) deve usar 8 colunas sem overflow.
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VolanteGrid(
                gameType: LotteryGameType.quina,
                selectedNumbers: const {1, 8, 9, 80},
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getCenter(find.text('01')).dy,
        closeTo(tester.getCenter(find.text('08')).dy, 0.1),
      );
      expect(
        tester.getCenter(find.text('09')).dy,
        greaterThan(tester.getCenter(find.text('01')).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Lotomania renderiza 100 células de 00 a 99, seleciona 00 e 99 e cabe em 320px sem overflow',
    (tester) async {
      var current = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SizedBox(
                    width: 500,
                    child: VolanteGrid(
                      gameType: LotteryGameType.lotomania,
                      selectedNumbers: current.toSet(),
                      onChanged: (next) => setState(() => current = next),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      for (var n = 0; n <= 99; n++) {
        expect(find.text(BrlFormatter.formatBall(n)), findsOneWidget);
      }
      expect(find.text('0 / 50 dezenas'), findsOneWidget);

      // Grade desktop 10x10 (00..09 na primeira linha, 10..19 na segunda).
      expect(
        tester.getCenter(find.text('00')).dy,
        closeTo(tester.getCenter(find.text('09')).dy, 0.1),
      );
      expect(
        tester.getCenter(find.text('10')).dy,
        greaterThan(tester.getCenter(find.text('00')).dy),
      );

      await tester.tap(find.text('99'));
      await tester.pump();
      await tester.tap(find.text('00'));
      await tester.pump();
      expect(current, [0, 99]);

      await tester.tap(find.text('Surpresinha'));
      await tester.pump();
      expect(current.length, 50);
      expect(current.toSet().length, 50);
      expect(current.every((n) => n >= 0 && n <= 99), isTrue);

      // Mobile 320px (288px útil) deve usar 6 colunas sem overflow.
      tester.view.physicalSize = const Size(320, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VolanteGrid(
                gameType: LotteryGameType.lotomania,
                selectedNumbers: const {0, 99},
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('00'), findsOneWidget);
      expect(find.text('99'), findsOneWidget);
      expect(
        tester.getCenter(find.text('00')).dy,
        closeTo(tester.getCenter(find.text('05')).dy, 0.1),
      );
      expect(
        tester.getCenter(find.text('06')).dy,
        greaterThan(tester.getCenter(find.text('00')).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Dupla Sena renderiza 01 a 50 com 10x5 desktop e 5x10 mobile sem overflow',
    (tester) async {
      var current = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SizedBox(
                    width: 500,
                    child: VolanteGrid(
                      gameType: LotteryGameType.duplaSena,
                      selectedNumbers: current.toSet(),
                      onChanged: (next) => setState(() => current = next),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      for (var n = 1; n <= 50; n++) {
        expect(find.text(BrlFormatter.formatBall(n)), findsOneWidget);
      }
      expect(find.text('00'), findsNothing);
      expect(find.text('51'), findsNothing);
      expect(find.text('0 / 15 dezenas'), findsOneWidget);

      await tester.tap(find.text('Surpresinha'));
      await tester.pump();
      expect(current.length, 6);
      expect(current.toSet().length, 6);
      expect(current.every((n) => n >= 1 && n <= 50), isTrue);

      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VolanteGrid(
                gameType: LotteryGameType.duplaSena,
                selectedNumbers: const {1, 5, 6, 50},
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getCenter(find.text('01')).dy,
        closeTo(tester.getCenter(find.text('05')).dy, 0.1),
      );
      expect(
        tester.getCenter(find.text('06')).dy,
        greaterThan(tester.getCenter(find.text('01')).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
