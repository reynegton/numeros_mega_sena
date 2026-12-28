import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/use_cases/historical_check_use_case.dart';

void main() {
  const useCase = HistoricalCheckUseCase();

  List<DrawResult> buildSyntheticHistory() {
    final history = <DrawResult>[];
    for (var contest = 1; contest <= 3100; contest++) {
      // Dezenas que não atingem 4 acertos contra [1..8] nem [10,20,30,40,50,60]
      final numbers = <int>[11, 12, 13, 14, 15, 16 + (contest % 40)];
      history.add(
        DrawResult(
          contestNumber: contest,
          numbers: numbers,
          source: DrawSource.api,
        ),
      );
    }

    // Substitui concursos específicos com acertos conhecidos contra [1, 2, 3, 4, 5, 6, 7, 8]
    history[499] = DrawResult(
      contestNumber: 500,
      numbers: [1, 2, 3, 4, 50, 51], // 4 acertos
      source: DrawSource.api,
    );
    history[1499] = DrawResult(
      contestNumber: 1500,
      numbers: [1, 2, 3, 4, 5, 52], // 5 acertos
      source: DrawSource.api,
    );
    history[2999] = DrawResult(
      contestNumber: 3000,
      numbers: [1, 2, 3, 4, 5, 6], // 6 acertos (acumulada)
      source: DrawSource.api,
      accumulated: true,
      senaPrize: 0.0,
      senaWinners: 0,
      quinaPrize: 45000.0,
      quadraPrize: 900.0,
    );

    // Simulação deve ser ignorada
    history.add(
      DrawResult.simulation(numbers: [1, 2, 3, 4, 5, 6], contestNumber: 9999),
    );

    return history;
  }

  group('HistoricalCheckUseCase', () {
    test('confere aposta simples de 6 dezenas contra 3.100 sorteios', () {
      final history = buildSyntheticHistory();
      final report = useCase.checkAgainstHistory(
        betNumbers: [6, 5, 4, 3, 2, 1],
        history: history,
      );

      expect(report.totalDrawsChecked, 3100);
      expect(report.totalSenaDraws, 1);
      expect(report.totalQuinaDraws, 1);
      expect(report.totalQuadraDraws, 1);
      expect(report.totalSenaPrizes, 1);
      expect(report.totalQuinaPrizes, 1);
      expect(report.totalQuadraPrizes, 1);
      expect(report.bestHitCount, 6);

      expect(
        report.winningMatches.map((m) => m.draw.contestNumber).toList(),
        [3000, 1500, 500],
      );
      expect(report.winningMatches.first.prizeBreakdown.senaAccumulatedWarning, isTrue);
    });

    test('confere aposta múltipla de 8 dezenas com prêmios combinatórios exatos', () {
      final history = buildSyntheticHistory();
      final report = useCase.checkAgainstHistory(
        betNumbers: [1, 2, 3, 4, 5, 6, 7, 8],
        history: history,
      );

      expect(report.totalDrawsChecked, 3100);
      expect(report.totalSenaDraws, 1);
      expect(report.totalQuinaDraws, 1);
      expect(report.totalQuadraDraws, 1);

      // Concurso 3000 (6 acertos): 1S + 12Qu + 15Q
      // Concurso 1500 (5 acertos): 3Qu + 15Q
      // Concurso 500  (4 acertos): 6Q
      expect(report.totalSenaPrizes, 1);
      expect(report.totalQuinaPrizes, 15);
      expect(report.totalQuadraPrizes, 36);
      expect(report.bestHitCount, 6);
      expect(report.winningMatches.first.draw.contestNumber, 3000);
      expect(report.winningMatches.first.prizeBreakdown.senaAccumulatedWarning, isTrue);
    });
  });
}
