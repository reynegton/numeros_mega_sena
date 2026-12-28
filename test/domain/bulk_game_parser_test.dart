import 'package:flutter_test/flutter_test.dart';
import 'package:mega_sena_conferencia/domain/use_cases/bulk_game_parser.dart';

void main() {
  const parser = BulkGameParser();

  group('BulkGameParser', () {
    test('aceita múltiplos separadores, zeros à esquerda, apostas múltiplas e rótulos', () {
      const input = '''
# Meus jogos da semana

Jogo 1: 04 12 23 35 48 59
1) 04-12-23-35-48-59
#02 - 1, 2, 3, 4, 5, 6, 7
05;10;15;20;25;30
08|16|24|32|40|48
09\t18\t27\t36\t45\t54
''';

      final result = parser.parse(input);
      expect(result.hasErrors, isFalse);
      expect(result.validGames, hasLength(6));

      expect(result.validGames[0].label, 'Jogo 1');
      expect(result.validGames[0].numbers, [4, 12, 23, 35, 48, 59]);

      expect(result.validGames[1].label, '1');
      expect(result.validGames[1].numbers, [4, 12, 23, 35, 48, 59]);

      expect(result.validGames[2].label, '#02');
      expect(result.validGames[2].numbers, [1, 2, 3, 4, 5, 6, 7]);

      expect(result.validGames[3].label, isNull);
      expect(result.validGames[3].numbers, [5, 10, 15, 20, 25, 30]);

      expect(result.validGames[4].numbers, [8, 16, 24, 32, 40, 48]);
      expect(result.validGames[5].numbers, [9, 18, 27, 36, 45, 54]);
    });

    test('reporta erros claros para cada tipo de linha inválida', () {
      const input = '''
01 02 03 04 05
01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21
00 02 03 04 05 06
01 02 03 04 05 61
01 02 03 04 05 05
01 02 ab 04 05 06
Jogo vazio:
01 02 -3 04 05 06
04 12 23 35 48 59
''';

      final result = parser.parse(input);
      expect(result.validGames, hasLength(1));
      expect(result.validGames.single.numbers, [4, 12, 23, 35, 48, 59]);
      expect(result.errors, hasLength(8));
      expect(result.errors[0].lineNumber, 1);
      expect(result.errors[0].message, contains('mínimo 6'));
      expect(result.errors[1].message, contains('máximo 20'));
      expect(result.errors[2].message, contains('01 a 60'));
      expect(result.errors[3].message, contains('01 a 60'));
      expect(result.errors[4].message, contains('duplicada'));
      expect(result.errors[5].message, contains('inválido'));
      expect(result.errors[6].message, contains('Nenhuma dezena'));
      expect(result.errors[7].message, contains('inválido'));
    });
  });
}
