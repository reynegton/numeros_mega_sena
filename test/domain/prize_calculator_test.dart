import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/models/draw_result.dart';
import 'package:mega_sena_conferencia/domain/use_cases/prize_calculator.dart';

void main() {
  const calculator = PrizeCalculator();

  group('PrizeCalculator - custos oficiais', () {
    test('calcula tabela oficial da Caixa com aposta simples a R\$ 6,00', () {
      expect(calculator.calculateGameCost(6), 6.0);
      expect(calculator.calculateGameCost(7), 42.0);
      expect(calculator.calculateGameCost(8), 168.0);
      expect(calculator.calculateGameCost(9), 504.0);
      expect(calculator.calculateGameCost(10), 1260.0);
      expect(calculator.calculateGameCost(15), 30030.0);
      expect(calculator.calculateGameCost(20), 232560.0);
    });

    test('permite preço base customizado (ex.: apostas antigas a R\$ 5,00)', () {
      expect(calculator.calculateGameCost(6, simpleBetPrice: 5.0), 5.0);
      expect(calculator.calculateGameCost(7, simpleBetPrice: 5.0), 35.0);
      expect(
        calculator.calculateTicketTheoreticalCost(
          gameNumberCounts: [6, 7],
          contestCount: 3,
          simpleBetPrice: 5.0,
        ),
        120.0,
      );
    });

    test('rejeita quantidade de dezenas inválida ou preço negativo', () {
      expect(() => calculator.calculateGameCost(5), throwsArgumentError);
      expect(() => calculator.calculateGameCost(21), throwsArgumentError);
      expect(
        () => calculator.calculateGameCost(6, simpleBetPrice: -1.0),
        throwsArgumentError,
      );
      expect(
        () => calculator.calculateTicketTheoreticalCost(
          gameNumberCounts: [6],
          contestCount: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  group('PrizeCalculator - combinatória exata', () {
    final officialDraw = DrawResult(
      contestNumber: 3099,
      numbers: [28, 30, 33, 43, 51, 57],
      source: DrawSource.api,
      accumulated: false,
      senaPrize: 10000000.0,
      quinaPrize: 50000.0,
      quadraPrize: 1000.0,
      senaWinners: 1,
      quinaWinners: 18,
      quadraWinners: 1883,
    );

    test('6 dezenas: 4->1Q, 5->1Qu, 6->1S', () {
      final quadra = calculator.calculateGamePrize(
        betSize: 6,
        hitCount: 4,
        draw: officialDraw,
      );
      expect(quadra.senaCount, 0);
      expect(quadra.quinaCount, 0);
      expect(quadra.quadraCount, 1);
      expect(quadra.grossPrize, 1000.0);
      expect(quadra.isWinner, isTrue);

      final quina = calculator.calculateGamePrize(
        betSize: 6,
        hitCount: 5,
        draw: officialDraw,
      );
      expect(quina.senaCount, 0);
      expect(quina.quinaCount, 1);
      expect(quina.quadraCount, 0);
      expect(quina.grossPrize, 50000.0);

      final sena = calculator.calculateGamePrize(
        betSize: 6,
        hitCount: 6,
        draw: officialDraw,
      );
      expect(sena.senaCount, 1);
      expect(sena.quinaCount, 0);
      expect(sena.quadraCount, 0);
      expect(sena.grossPrize, 10000000.0);
      expect(sena.senaAccumulatedWarning, isFalse);
    });

    test('7 dezenas: 4->3Q, 5->2Qu+5Q, 6->1S+6Qu', () {
      final quadra = calculator.calculateGamePrize(
        betSize: 7,
        hitCount: 4,
        draw: officialDraw,
      );
      expect(quadra.senaCount, 0);
      expect(quadra.quinaCount, 0);
      expect(quadra.quadraCount, 3);
      expect(quadra.grossPrize, 3000.0);

      final quina = calculator.calculateGamePrize(
        betSize: 7,
        hitCount: 5,
        draw: officialDraw,
      );
      expect(quina.senaCount, 0);
      expect(quina.quinaCount, 2);
      expect(quina.quadraCount, 5);
      expect(quina.grossPrize, 105000.0);

      final sena = calculator.calculateGamePrize(
        betSize: 7,
        hitCount: 6,
        draw: officialDraw,
      );
      expect(sena.senaCount, 1);
      expect(sena.quinaCount, 6);
      expect(sena.quadraCount, 0);
      expect(sena.grossPrize, 10300000.0);
    });

    test('8 dezenas: 4->6Q, 5->3Qu+15Q, 6->1S+12Qu+15Q', () {
      final quadra = calculator.calculateGamePrize(
        betSize: 8,
        hitCount: 4,
        draw: officialDraw,
      );
      expect(quadra.quadraCount, 6);
      expect(quadra.quinaCount, 0);
      expect(quadra.senaCount, 0);

      final quina = calculator.calculateGamePrize(
        betSize: 8,
        hitCount: 5,
        draw: officialDraw,
      );
      expect(quina.senaCount, 0);
      expect(quina.quinaCount, 3);
      expect(quina.quadraCount, 15);

      final sena = calculator.calculateGamePrize(
        betSize: 8,
        hitCount: 6,
        draw: officialDraw,
      );
      expect(sena.senaCount, 1);
      expect(sena.quinaCount, 12);
      expect(sena.quadraCount, 15);
      expect(sena.grossPrize, 10615000.0);
    });

    test('10 dezenas com 6 acertos: 1S+24Qu+90Q', () {
      final sena = calculator.calculateGamePrize(
        betSize: 10,
        hitCount: 6,
        draw: officialDraw,
      );
      expect(sena.senaCount, 1);
      expect(sena.quinaCount, 24);
      expect(sena.quadraCount, 90);
      expect(sena.grossPrize, 11290000.0);
    });

    test('20 dezenas não sofre overflow e calcula combinações exatas', () {
      expect(calculator.simpleCombinationsCount(20), 38760);

      final sena = calculator.calculateGamePrize(
        betSize: 20,
        hitCount: 6,
        draw: officialDraw,
      );
      expect(sena.senaCount, 1);
      expect(sena.quinaCount, 84); // C(6,5) * C(14,1)
      expect(sena.quadraCount, 1365); // C(6,4) * C(14,2)
      expect(sena.grossPrize, 10000000.0 + 84 * 50000.0 + 1365 * 1000.0);
    });

    test('menos de 4 acertos não gera prêmio', () {
      final breakdown = calculator.calculateGamePrize(
        betSize: 10,
        hitCount: 3,
        draw: officialDraw,
      );
      expect(breakdown.senaCount, 0);
      expect(breakdown.quinaCount, 0);
      expect(breakdown.quadraCount, 0);
      expect(breakdown.grossPrize, 0.0);
      expect(breakdown.isWinner, isFalse);
    });

    test('sorteio manual provisório sem rateio retorna grossPrize null', () {
      final manualDraw = DrawResult.manualProvisional(
        contestNumber: 3100,
        numbers: [1, 2, 3, 4, 5, 6],
      );

      final breakdown = calculator.calculateGamePrize(
        betSize: 7,
        hitCount: 5,
        draw: manualDraw,
      );
      expect(breakdown.senaCount, 0);
      expect(breakdown.quinaCount, 2);
      expect(breakdown.quadraCount, 5);
      expect(breakdown.grossPrize, isNull);
      expect(breakdown.isWinner, isTrue);
    });

    test('sinaliza senaAccumulatedWarning quando Sena acumulou', () {
      final accumulatedDraw = DrawResult(
        contestNumber: 2800,
        numbers: [1, 13, 19, 46, 50, 57],
        source: DrawSource.api,
        accumulated: true,
        senaPrize: 0.0,
        quinaPrize: 47024.0,
        quadraPrize: 890.0,
        senaWinners: 0,
      );

      final breakdown = calculator.calculateGamePrize(
        betSize: 6,
        hitCount: 6,
        draw: accumulatedDraw,
      );
      expect(breakdown.senaCount, 1);
      expect(breakdown.senaAccumulatedWarning, isTrue);
    });
  });
}
