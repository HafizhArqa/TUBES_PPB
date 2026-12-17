/// Indonesian date & time formatting utilities (locale-init independent).
abstract final class DateFormatter {
  static const List<String> _monthsFull = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = <String>[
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

  static const List<String> _daysFull = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// Example: `30 November 2026`
  static String formatFull(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsFull[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Example: `Senin, 30 November 2026`
  static String formatWithDay(DateTime date) {
    final dayName = _daysFull[date.weekday - 1];
    return '$dayName, ${formatFull(date)}';
  }

  /// Example: `30 Nov 2026`
  static String formatShort(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsShort[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Example: `30 Nov`
  static String formatDayMonth(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthsShort[date.month - 1];
    return '$day $month';
  }

  /// Example: `Nov 2026`
  static String formatMonthYear(DateTime date) {
    final month = _monthsShort[date.month - 1];
    return '$month ${date.year}';
  }

  /// Example: `27/11/2026` (used in payment confirmation date picker)
  static String formatNumeric(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Example: `05 Nov 2026, 14:30 WIB`
  static String formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${formatShort(date)}, $hour:$minute WIB';
  }

  /// Example: `Baru saja`, `10 mnt lalu`, `2 jam lalu`, `Kemarin`, `30 Nov 2026`
  static String formatRelative(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(date);

    if (diff.isNegative) {
      return formatShort(date);
    }
    if (diff.inMinutes < 1) {
      return 'Baru saja';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m lalu';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}j lalu';
    }
    if (diff.inDays == 1) {
      return 'Kemarin';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    }
    return formatShort(date);
  }

  /// Example: `H-3`, `Hari Ini`, `Terlambat 2 Hari`
  static String formatDueCountdown(DateTime dueDate, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final diffDays = target.difference(today).inDays;

    if (diffDays > 0) {
      return 'H-$diffDays';
    }
    if (diffDays == 0) {
      return 'Hari Ini';
    }
    return 'Terlambat ${diffDays.abs()} Hari';
  }

  /// Parses an ISO-8601 string safely, returning `null` if invalid.
  static DateTime? parseIso(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }
}
