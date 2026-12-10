import 'dart:math';

/// Generates and validates bank transfer reference codes in `TRF-YYYYMMDD-XXXX` format.
abstract final class TrfCodeGenerator {
  static final Random _random = Random();
  static final RegExp _pattern = RegExp(r'^TRF-\d{8}-[A-Z0-9]{4}$');

  /// Generates a fresh transfer reference code, e.g. `TRF-20261127-8492`.
  static String generate({DateTime? date, Random? random}) {
    final targetDate = date ?? DateTime.now();
    final rng = random ?? _random;

    final year = targetDate.year.toString().padLeft(4, '0');
    final month = targetDate.month.toString().padLeft(2, '0');
    final day = targetDate.day.toString().padLeft(2, '0');
    final suffix = (1000 + rng.nextInt(9000)).toString();

    return 'TRF-$year$month$day-$suffix';
  }

  /// Validates whether [code] matches `TRF-YYYYMMDD-XXXX`.
  static bool isValid(String code) {
    return _pattern.hasMatch(code.trim().toUpperCase());
  }
}
