class Formatters {
  /// 25000 -> "Rp 25.000"
  static String rupiah(int v) {
    final isNegative = v < 0;
    final s = v.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return isNegative ? '-Rp $buf' : 'Rp $buf';
  }

  /// DateTime(2026, 4, 9) -> "09/04/2026"
  static String date(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }
}
