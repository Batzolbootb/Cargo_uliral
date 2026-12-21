/// Аппын тогтмол тохиргоо.
library;

/// TODO(оюутан): өөрийн оюутны кодоор солино. Тариф сүүлийн цифрээс бодогдоно.
const studentCode = '23B1NUM2025';

/// 1 кг-ийн тариф (₮) = 2500 + 100 × (оюутны кодын сүүлийн цифр).
final int tariffPerKg = tariffForCode(studentCode);

int tariffForCode(String code) => 2500 + 100 * int.parse(code[code.length - 1]);

/// Хамгийн доод үнэ (₮).
const minPrice = 3000;

/// Нэг ачааны жингийн дээд хязгаар (1000 кг), граммаар.
const maxWeightGrams = 1000 * 1000;

/// Өгөгдлийн сан анх үүсэхэд нэмэгдэх туршилтын админ. Нууц үг нь README-д;
/// кодод зөвхөн PBKDF2 hash нь байна: `pbkdf2$давталт$salt$hash`.
const seedAdminName = 'Карго админ';
const seedAdminPhone = '99000000';
const seedAdminPasswordHash =
    r'pbkdf2$20000$iWcxClykJG3BTSuwDr4cqg==$Yd/0DAqPXm+7gxFXALs8ovaGNNyz1Kwn7diH8IYqEmo=';
