const List<String> _monthNamesId = <String>[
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

const List<String> _monthShortNamesId = <String>[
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

const List<String> _dayNamesId = <String>[
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Mengubah tanggal menjadi string date-only `YYYY-MM-DD`.
String normalizeDateOnly(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${_twoDigits(date.month)}-${_twoDigits(date.day)}';
}

/// Parse string date-only `YYYY-MM-DD` menjadi [DateTime] UTC tengah malam.
DateTime parseDateOnly(String value) {
  final parts = value.split('-');
  if (parts.length != 3) {
    throw FormatException('Format tanggal tidak valid: $value');
  }
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);
  return DateTime.utc(year, month, day);
}

/// Semua tanggal inklusif dari [start] sampai [end] sebagai `YYYY-MM-DD`.
List<String> dateStringsInclusive(DateTime start, DateTime end) {
  final startDate = DateTime.utc(start.year, start.month, start.day);
  final endDate = DateTime.utc(end.year, end.month, end.day);
  final result = <String>[];
  for (
    var current = startDate;
    !current.isAfter(endDate);
    current = current.add(const Duration(days: 1))
  ) {
    result.add(normalizeDateOnly(current));
  }
  return result;
}

String formatDateIdLong(DateTime date) {
  final dayName = _dayNamesId[date.weekday - 1];
  return '$dayName, ${date.day} ${_monthNamesId[date.month - 1]} ${date.year}';
}

String formatDateIdShort(DateTime date) {
  return '${date.day} ${_monthShortNamesId[date.month - 1]} ${date.year}';
}

String formatDateIdFromIso(String isoDate) {
  try {
    return formatDateIdShort(parseDateOnly(isoDate));
  } on Object {
    return isoDate;
  }
}

String formatMonthYearId(DateTime date) {
  return '${_monthNamesId[date.month - 1]} ${date.year}';
}

String formatDayMonthId(DateTime date) {
  return '${date.day} ${_monthShortNamesId[date.month - 1]}';
}

String formatDateTimeIdFromIso(String isoString) {
  final dateTime = DateTime.tryParse(isoString)?.toLocal();
  if (dateTime == null) {
    return isoString;
  }
  final hour = _twoDigits(dateTime.hour);
  final minute = _twoDigits(dateTime.minute);
  return '${formatDateIdShort(dateTime)}, $hour:$minute';
}
