import 'package:intl/intl.dart';

/// Formatting helpers for Brazilian Real values, dates, percentages, and balls.
abstract final class BrlFormatter {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: r'R$',
  );

  static final DateFormat _dateFormatter = DateFormat('dd/MM/yyyy');

  static final NumberFormat _percentFormatter = NumberFormat.decimalPatternDigits(
    locale: 'pt_BR',
    decimalDigits: 1,
  );

  static String formatCurrency(double value) => _currencyFormatter.format(value);

  static String formatDate(DateTime? date) {
    if (date == null) return '-';
    return _dateFormatter.format(date);
  }

  static String formatBall(int number) => number.toString().padLeft(2, '0');

  static String formatNumbers(List<int> numbers) {
    return numbers.map(formatBall).join(' - ');
  }

  static String formatPercent(double? percent) {
    if (percent == null) return '-';
    return '${_percentFormatter.format(percent)}%';
  }
}
