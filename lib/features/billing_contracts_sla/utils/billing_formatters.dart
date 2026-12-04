import 'dart:math';

import 'package:intl/intl.dart';

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

const List<String> _bulanPendekId = [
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

final Random _random = Random();

String formatRupiah(num value) {
  return _rupiahFormatter.format(value);
}

String formatTanggalId(DateTime date) {
  final bulan = _bulanPendekId[date.month - 1];
  return '${date.day} $bulan ${date.year}';
}

String generateTrfCode({DateTime? date}) {
  final target = date ?? DateTime.now();
  final datePart = DateFormat('yyyyMMdd').format(target);
  final randomPart = (_random.nextInt(9000) + 1000).toString();
  return 'TRF-$datePart-$randomPart';
}
