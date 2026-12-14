class Fmt {
  Fmt._();

  static const List<String> _monthShort = [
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
  static const List<String> _monthLong = [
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

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 09.24
  static String time(DateTime d) => '${_two(d.hour)}.${_two(d.minute)}';

  /// 8 Nov 2026
  static String dateShort(DateTime d) =>
      '${d.day} ${_monthShort[d.month - 1]} ${d.year}';

  /// 8 Nov 2026, 09.24
  static String dateTime(DateTime d) => '${dateShort(d)}, ${time(d)}';

  /// 8 Nov 2026 · 09.24
  static String dateTimeDot(DateTime d) => '${dateShort(d)} · ${time(d)}';

  /// November 2026
  static String monthYear(DateTime d) => '${_monthLong[d.month - 1]} ${d.year}';

  /// Hari ini / Kemarin / 8 Nov 2026
  static String relativeDay(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final that = DateTime(d.year, d.month, d.day);
    final diff = today.difference(that).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    return dateShort(d);
  }

  /// Memecah paragraf menjadi kalimat-kalimat pendek.
  static List<String> sentences(String text) {
    return text
        .split(RegExp(r'\.\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => s.endsWith('.') ? s : '$s.')
        .toList();
  }

  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }
}
