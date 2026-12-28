/// Uma linha válida de aposta extraída pelo parser em lote.
class ParsedGameLine {
  ParsedGameLine({
    required this.lineNumber,
    required List<int> numbers,
    this.label,
  }) : numbers = List.unmodifiable(numbers);

  final int lineNumber;
  final List<int> numbers;
  final String? label;
}

/// Erro de validação encontrado em uma linha específica do texto colado.
class BulkParseError {
  const BulkParseError({
    required this.lineNumber,
    required this.rawLine,
    required this.message,
  });

  final int lineNumber;
  final String rawLine;
  final String message;
}

/// Resultado da análise de texto em lote contendo jogos válidos e erros por linha.
class BulkParseResult {
  BulkParseResult({
    required List<ParsedGameLine> validGames,
    required List<BulkParseError> errors,
  }) : validGames = List.unmodifiable(validGames),
       errors = List.unmodifiable(errors);

  final List<ParsedGameLine> validGames;
  final List<BulkParseError> errors;

  bool get hasErrors => errors.isNotEmpty;
}

/// Faz o parsing de múltiplas apostas coladas em texto livre com validação linha a linha.
class BulkGameParser {
  const BulkGameParser();

  static final RegExp _hashLabelPattern = RegExp(r'^(#\d+)\s*[-:]\s*(.*)$');
  static final RegExp _labelPattern = RegExp(r'^([^:)]+?)\s*[:)]\s*(.*)$');
  static final RegExp _dashBetweenDigitsPattern = RegExp(
    r'(?<=\d)(?:-(?=\d)|\s+-\s+(?=\d))',
  );
  static final RegExp _tokenSeparatorPattern = RegExp(r'[\s,;|/\t]+');
  static final RegExp _digitsOnlyPattern = RegExp(r'^\d+$');

  BulkParseResult parse(String input) {
    final validGames = <ParsedGameLine>[];
    final errors = <BulkParseError>[];

    final lines = input.split(RegExp(r'\r?\n'));
    for (var index = 0; index < lines.length; index++) {
      final lineNumber = index + 1;
      final rawLine = lines[index];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) continue;

      String? label;
      var numbersPart = trimmed;

      if (trimmed.startsWith('#')) {
        final hashLabelMatch = _hashLabelPattern.firstMatch(trimmed);
        if (hashLabelMatch == null) {
          // Linha de comentário comum iniciada por `#`.
          continue;
        }
        label = hashLabelMatch.group(1)!.trim();
        numbersPart = hashLabelMatch.group(2)!.trim();
      } else {
        final labelMatch = _labelPattern.firstMatch(trimmed);
        if (labelMatch != null) {
          final candidateLabel = labelMatch.group(1)!.trim();
          final candidateNumbers = labelMatch.group(2)!.trim();
          if (candidateLabel.isNotEmpty) {
            label = candidateLabel;
            numbersPart = candidateNumbers;
          }
        }
      }

      if (numbersPart.isEmpty) {
        errors.add(
          BulkParseError(
            lineNumber: lineNumber,
            rawLine: rawLine,
            message: 'Nenhuma dezena encontrada após o rótulo.',
          ),
        );
        continue;
      }

      final normalizedSeparators = numbersPart.replaceAll(
        _dashBetweenDigitsPattern,
        ' ',
      );
      final tokens = normalizedSeparators
          .split(_tokenSeparatorPattern)
          .where((token) => token.isNotEmpty)
          .toList(growable: false);

      final parsedNumbers = <int>[];
      final seen = <int>{};
      String? errorMessage;

      for (final token in tokens) {
        if (!_digitsOnlyPattern.hasMatch(token)) {
          errorMessage = 'Valor inválido: "$token". Informe apenas números de 01 a 60.';
          break;
        }

        final number = int.parse(token);
        if (number < 1 || number > 60) {
          errorMessage = 'Dezena fora do intervalo permitido (01 a 60): "$token".';
          break;
        }

        if (!seen.add(number)) {
          errorMessage =
              'Dezena duplicada na linha: ${number.toString().padLeft(2, '0')}.';
          break;
        }

        parsedNumbers.add(number);
      }

      if (errorMessage != null) {
        errors.add(
          BulkParseError(
            lineNumber: lineNumber,
            rawLine: rawLine,
            message: errorMessage,
          ),
        );
        continue;
      }

      if (parsedNumbers.length < 6) {
        errors.add(
          BulkParseError(
            lineNumber: lineNumber,
            rawLine: rawLine,
            message:
                'A aposta deve ter no mínimo 6 dezenas (encontradas ${parsedNumbers.length}).',
          ),
        );
        continue;
      }

      if (parsedNumbers.length > 20) {
        errors.add(
          BulkParseError(
            lineNumber: lineNumber,
            rawLine: rawLine,
            message:
                'A aposta deve ter no máximo 20 dezenas (encontradas ${parsedNumbers.length}).',
          ),
        );
        continue;
      }

      parsedNumbers.sort();
      validGames.add(
        ParsedGameLine(
          lineNumber: lineNumber,
          numbers: parsedNumbers,
          label: label,
        ),
      );
    }

    return BulkParseResult(
      validGames: validGames,
      errors: errors,
    );
  }
}
