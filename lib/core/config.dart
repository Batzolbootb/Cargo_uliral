/// Аппын тогтмол тохиргоо.
library;

/// Оюутны код. Тариф сүүлийн цифрээс нь бодогдоно; солибол firestore.rules-ийн
/// priceFor-ийг мөн засаж deploy хийнэ.
const studentCode = '23B1NUM2025';

/// 1 кг-ийн тариф (₮) = 2500 + 100 × (оюутны кодын сүүлийн цифр).
final int tariffPerKg = tariffForCode(studentCode);

int tariffForCode(String code) => 2500 + 100 * int.parse(code[code.length - 1]);

/// Хамгийн доод үнэ (₮).
const minPrice = 3000;

/// Нэг ачааны жингийн дээд хязгаар (1000 кг), граммаар.
const maxWeightGrams = 1000 * 1000;

/// Firebase Auth утас, нууц үгээр шууд нэвтрүүлдэггүй тул утаснаас имэйл хэлбэр
/// үүсгэнэ. Ийм шуудан байхгүй, хэрэглэгчид харагдахгүй. firestore.rules-д мөн бий.
String loginEmail(String phone) => '$phone@kargo.app';
