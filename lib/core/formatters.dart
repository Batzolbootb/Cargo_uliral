/// 1234567 → «1,234,567₮»
String formatMoney(int amount) {
  final digits = amount.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'),
        (_) => ',',
      );
  return '$digits₮';
}

/// 2500 г → «2.5 кг»
String formatWeight(int grams) => '${formatKg(grams)} кг';

/// 2500 г → «2.5» (жингийн талбарт)
String formatKg(int grams) =>
    (grams / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

/// «2026.12.22 09:05»
String formatDateTime(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}.${two(d.month)}.${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}
