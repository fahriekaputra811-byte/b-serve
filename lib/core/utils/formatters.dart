class Formatters {
  /// 25000 -> "Rp 25.000"
  static String rupiah(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp $buf';
  }

  static String date(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
