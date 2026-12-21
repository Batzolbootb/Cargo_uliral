import 'config.dart';

/// Ачааны үнэ (₮) = жин × тариф, бүхэл төгрөгт дугуйлна, доод тал нь [minPrice].
///
/// Жинг граммаар (int) авдаг: 1.234 кг-ийг double-оор үржүүлбэл
/// 3084.9999… гарч дугуйлалт алдаж болзошгүй. Бүхэл тоонд +500 нэмээд 1000-д
/// бүхлээр хуваах нь хагасыг дээш дугуйлсантай тэнцүү.
int calculatePrice(int weightGrams, {int? tariff}) {
  final price = (weightGrams * (tariff ?? tariffPerKg) + 500) ~/ 1000;
  return price < minPrice ? minPrice : price;
}
