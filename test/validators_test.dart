import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/formatters.dart';
import 'package:kargo/core/validators.dart';

void main() {
  test('утас: 8 оронтой, 6–9-өөр эхэлнэ', () {
    for (final ok in ['60000000', '77112233', '88112233', '99112233', ' 99112233 ']) {
      expect(validatePhone(ok), isNull, reason: ok);
    }
    for (final bad in [null, '', '9911223', '991122334', '59112233', '9911223a']) {
      expect(validatePhone(bad), isNotNull, reason: '$bad');
    }
  });

  test('нууц үг хамгийн багадаа 6 тэмдэгт, нэр 2 тэмдэгт', () {
    expect(validatePassword('12345'), isNotNull);
    expect(validatePassword('123456'), isNull);
    expect(validateName(' Б '), isNotNull);
    expect(validateName('Бат'), isNull);
  });

  test('трак код: 8–20 тэмдэгт, зөвхөн латин үсэг, тоо', () {
    for (final ok in ['ABCD1234', 'abcd1234', '12345678', 'A' * 20]) {
      expect(validateTrackCode(ok), isNull, reason: ok);
    }
    for (final bad in [null, '', 'ABC1234', 'A' * 21, 'ABCD-1234', 'ABCD 1234', 'АБВГ1234']) {
      expect(validateTrackCode(bad), isNotNull, reason: '$bad');
    }
  });

  test('трак код том үсгээр, зайгүй хадгалагдана', () {
    expect(normalizeTrackCode(' abcd1234 '), 'ABCD1234');
  });

  test('жин: 0-ээс их, 1000 кг хүртэл', () {
    for (final ok in ['0.001', '2.5', '2,5', '1000', '1000.000']) {
      expect(validateWeight(ok), isNull, reason: ok);
    }
    for (final bad in [null, '', '0', '0.000', '-1', '1000.001', '1.2345', 'abc', '1.', '9' * 30]) {
      expect(validateWeight(bad), isNotNull, reason: '$bad');
    }
  });

  test('кг-ийг граммд алдаагүй хөрвүүлнэ', () {
    expect(parseWeightGrams('1.234'), 1234);
    expect(parseWeightGrams('2,5'), 2500);
    expect(parseWeightGrams('0.05'), 50);
    expect(parseWeightGrams('7'), 7000);
  });

  test('тайлбар хоосон биш, 200 тэмдэгт хүртэл', () {
    expect(validateDescription('  '), isNotNull);
    expect(validateDescription('Гутал'), isNull);
    expect(validateDescription('a' * 201), isNotNull);
  });

  test('мөнгө, жин, огнооны бичлэг', () {
    expect(formatMoney(0), '0₮');
    expect(formatMoney(3000), '3,000₮');
    expect(formatMoney(1234567), '1,234,567₮');
    expect(formatWeight(2500), '2.5 кг');
    expect(formatWeight(1234), '1.234 кг');
    expect(formatWeight(100000), '100 кг');
    expect(formatDateTime(DateTime(2026, 12, 2, 9, 5)), '2026.12.02 09:05');
  });
}
