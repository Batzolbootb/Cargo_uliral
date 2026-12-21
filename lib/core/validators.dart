// Формын талбарын шалгалт. TextFormField.validator: алдаагүй бол null,
// алдаатай бол хэрэглэгчид харуулах мессеж буцаана.

import 'config.dart';

final _phonePattern = RegExp(r'^[6-9]\d{7}$');
final _trackPattern = RegExp(r'^[A-Z0-9]+$');
final _weightPattern = RegExp(r'^\d+([.,]\d{1,3})?$');

String? validateName(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Нэрээ оруулна уу';
  if (v.length < 2) return 'Нэр хамгийн багадаа 2 тэмдэгт';
  return null;
}

/// 8 оронтой, 6–9-өөр эхэлнэ.
String? validatePhone(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Утасны дугаараа оруулна уу';
  if (!_phonePattern.hasMatch(v)) return 'Утас 8 оронтой, 6–9-өөр эхэлнэ';
  return null;
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'Нууц үгээ оруулна уу';
  if (v.length < 6) return 'Нууц үг хамгийн багадаа 6 тэмдэгт';
  return null;
}

/// Хадгалах, харьцуулах хэлбэр: зайгүй, том үсгээр.
String normalizeTrackCode(String value) => value.trim().toUpperCase();

/// 8–20 тэмдэгт, зөвхөн латин үсэг, тоо.
String? validateTrackCode(String? value) {
  final v = normalizeTrackCode(value ?? '');
  if (v.isEmpty) return 'Трак кодоо оруулна уу';
  if (!_trackPattern.hasMatch(v)) return 'Зөвхөн латин үсэг, тоо ашиглана';
  if (v.length < 8 || v.length > 20) return 'Трак код 8–20 тэмдэгт байна';
  return null;
}

String? validateDescription(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Барааны тайлбар оруулна уу';
  if (v.length > 200) return 'Тайлбар 200 тэмдэгтээс хэтрэхгүй';
  return null;
}

/// «2.5» эсвэл «2,5» кг → 2500 г. Тоо биш бол null.
int? parseWeightGrams(String value) {
  final v = value.trim();
  if (!_weightPattern.hasMatch(v)) return null;
  final parts = v.split(RegExp('[.,]'));
  final kg = int.tryParse(parts[0]);
  if (kg == null) return null;
  final grams = parts.length == 1 ? 0 : int.parse(parts[1].padRight(3, '0'));
  return kg * 1000 + grams;
}

/// 0-ээс их, 1000 кг хүртэл.
String? validateWeight(String? value) {
  final v = value?.trim() ?? '';
  if (v.isEmpty) return 'Жингээ оруулна уу';
  final grams = parseWeightGrams(v);
  if (grams == null) return 'Тоо оруулна уу (жишээ: 2.5)';
  if (grams <= 0) return 'Жин 0-ээс их байна';
  if (grams > maxWeightGrams) return 'Жин 1000 кг-аас хэтрэхгүй';
  return null;
}
