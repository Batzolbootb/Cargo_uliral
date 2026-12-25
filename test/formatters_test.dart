import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/formatters.dart';

void main() {
  test('мөнгө мянгатын таслалтай', () {
    expect(formatMoney(0), '0₮');
    expect(formatMoney(3000), '3,000₮');
    expect(formatMoney(1234567), '1,234,567₮');
  });

  test('жин кг-аар, илүү тэггүй', () {
    expect(formatWeight(2500), '2.5 кг');
    expect(formatWeight(1234), '1.234 кг');
    expect(formatWeight(100000), '100 кг');
  });

  test('огноо', () {
    expect(formatDateTime(DateTime(2026, 12, 2, 9, 5)), '2026.12.02 09:05');
  });
}
