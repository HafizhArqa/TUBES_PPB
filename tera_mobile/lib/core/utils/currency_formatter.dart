import 'package:intl/intl.dart';

/// Indonesian Rupiah formatting & parsing helpers.
abstract final class CurrencyFormatter {
  static final NumberFormat _decimalFormat = NumberFormat('#,##0', 'id_ID');

  /// Formats a numeric value into Indonesian Rupiah, e.g. `Rp 2.250.000`.
  static String format(
    num amount, {
    bool withSymbol = true,
    bool compact = false,
  }) {
    final isNegative = amount < 0;
    final absValue = amount.abs();
    final sign = isNegative ? '-' : '';
    final prefix = withSymbol ? 'Rp ' : '';

    if (compact) {
      if (absValue >= 1000000000) {
        final billions = absValue / 1000000000;
        return '$sign$prefix${_formatCompactDecimal(billions)} M';
      }
      if (absValue >= 1000000) {
        final millions = absValue / 1000000;
        return '$sign$prefix${_formatCompactDecimal(millions)} jt';
      }
      if (absValue >= 1000) {
        final thousands = absValue / 1000;
        return '$sign$prefix${_formatCompactDecimal(thousands)} rb';
      }
    }

    final formattedNumber = _decimalFormat.format(absValue.round());
    return '$sign$prefix$formattedNumber';
  }

  /// Formats a monthly rental price, e.g. `Rp 450.000 /bln`.
  static String formatPerMonth(num amount) {
    return '${format(amount)} /bln';
  }

  /// Formats a signed SLA deduction amount, e.g. `-Rp 112.500`.
  static String formatDeduction(num amount) {
    final absValue = amount.abs();
    return '-${format(absValue)}';
  }

  /// Parses an Indonesian Rupiah string like `Rp 2.137.500` into an integer.
  static int parse(String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) return 0;
    return int.tryParse(digitsOnly) ?? 0;
  }

  static String _formatCompactDecimal(double value) {
    final rounded = (value * 10).round() / 10;
    if (rounded == rounded.truncateToDouble()) {
      return rounded.toInt().toString();
    }
    return rounded.toStringAsFixed(1).replaceAll('.', ',');
  }
}
