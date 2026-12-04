/// Utilitas pemformatan mata uang Rupiah dan teks untuk Modul 3 (Katalog & Keranjang).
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

  /// Format tanggal lokal Indonesia sederhana, misal `12 Des 2026`.
  static String shortDateId(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Generator nomor referensi RFQ untuk pengajuan baru.
  static String generateRfqCode(DateTime now, int sequence) {
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(4, '0');
    return 'TERA/RFQ/$y$m/$seq';
  }
}

