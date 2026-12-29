import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/ui/core/formatters/brl_formatter.dart';
import 'package:mega_sena_conferencia/ui/core/theme/app_theme.dart';
import 'package:mega_sena_conferencia/ui/core/widgets/volante_grid.dart';

void main() {
  Widget buildSubject({
    required Set<int> selected,
    required ValueChanged<List<int>> onChanged,
    int minSelection = 6,
    int maxSelection = 20,
    bool showActions = true,
    String? title,
  }) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: VolanteGrid(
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
}
