/// Utilitas pemformatan mata uang Rupiah, tanggal lokal ID, dan kode RFQ.
class TeraFormatter {
  TeraFormatter._();

  /// Format angka bulat ke format Rupiah Indonesia, misal `Rp 71.400.000`.
  static String rupiah(int amount, {bool withPrefix = true}) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    final sign = isNegative ? '-' : '';
    return withPrefix ? '${sign}Rp $buffer' : '$sign$buffer';
  }

  /// Generator nomor referensi RFQ untuk pengajuan baru.
  static String generateRfqCode(DateTime now, int sequence) {
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(4, '0');
    return 'TERA/RFQ/$y$m/$seq';
  }
}

