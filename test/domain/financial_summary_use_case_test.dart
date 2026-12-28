import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/models/ticket.dart';
import 'package:mega_sena_conferencia/domain/use_cases/financial_summary_use_case.dart';

void main() {
  const useCase = FinancialSummaryUseCase();
  final now = DateTime(2026, 12, 28);

  group('FinancialSummaryUseCase', () {
    test('calcula balanço com avulso, Teimosinha, Bolão, pendentes e ignora simulação', () {
      final tickets = [
        // Avulso no 3098: gastou 6, ganhou Quadra de 800
        Ticket(
          id: 't1',
          startContest: 3098,
          games: [
            TicketGame(id: 'g1', numbers: [1, 2, 3, 4, 20, 21]),
          ],
          amountPaid: 6.0,
          createdAt: now,
        ),
        // Teimosinha de 3 concursos (3098, 3099, 3100): gastou 18
        // 3098 -> sem prêmio; 3099 -> manual sem rateio com Quadra; 3100 -> pendente
        Ticket(
          id: 't2',
          startContest: 3098,
          contestCount: 3,
          games: [
            TicketGame(id: 'g2', numbers: [10, 11, 12, 13, 30, 31]),
          ],
          amountPaid: 18.0,
          createdAt: now,
        ),
        // Bolão (2 de 10 cotas = 20%), valor pago customizado com taxa: 50
        // No 3098 fez Quina de 40.000 bruto -> minha cota = 8.000
        Ticket(
          id: 't3',
          startContest: 3098,
          isBolao: true,
          totalShares: 10,
          myShares: 2,
          games: [
            TicketGame(id: 'g3', numbers: [1, 2, 3, 4, 5, 40]),
          ],
          amountPaid: 50.0,
          createdAt: now,
        ),
      ];

      final draws = <int, DrawResult>{
        3098: DrawResult(
          contestNumber: 3098,
          numbers: [1, 2, 3, 4, 5, 6],
          source: DrawSource.api,
          senaPrize: 10000000.0,
          quinaPrize: 40000.0,
          quadraPrize: 800.0,
        ),
        3099: DrawResult.manualProvisional(
          contestNumber: 3099,
          numbers: [10, 11, 12, 13, 50, 51],
        ),
        // Simulação para o 3100 deve ser completamente ignorada no financeiro!
        3100: DrawResult.simulation(
          contestNumber: 3100,
          numbers: [10, 11, 12, 13, 30, 31],
        ),
      };

      final summary = useCase.calculate(
        tickets: tickets,
        drawsByContest: draws,
      );

      expect(summary.totalTickets, 3);
      expect(summary.checkedContestsCount, 4); // t1:3098, t2:3098, t2:3099, t3:3098
      expect(summary.pendingContestsCount, 1); // t2:3100 (simulação ignorada)
      expect(summary.totalSpent, 74.0);
      expect(summary.totalWon, 8800.0); // 800 + 8000 (manual sem rateio não entra)
      expect(summary.netBalance, 8726.0);
      expect(summary.roiPercent, closeTo((8726.0 / 74.0) * 100.0, 1e-6));
      expect(summary.totalSenas, 0);
      expect(summary.totalQuinas, 1);
      expect(summary.totalQuadras, 2); // t1:3098 e t2:3099 (manual)
      expect(summary.pendingPrizeConfirmations, 1);
    });

    test('retorna roiPercent null quando não há gasto', () {
      final summary = useCase.calculate(
        tickets: const [],
        drawsByContest: const {},
      );
      expect(summary.totalSpent, 0.0);
      expect(summary.totalWon, 0.0);
      expect(summary.netBalance, 0.0);
      expect(summary.roiPercent, isNull);
    });
  });
}
