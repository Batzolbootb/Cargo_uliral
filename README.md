# Карго

Гадаадаас ирэх ачааг бүртгэж, явцыг нь хянах Flutter апп. Хөгжүүлэлт үргэлжилж байна.

## Ажиллуулах

```bash
flutter pub get
flutter run -d chrome --web-port 5000   # хөтөч дээр
flutter run                             # Android утас, эмулятор дээр
flutter analyze
flutter test
```

Chrome-д `--web-port 5000`-ыг заавал өгнө. Хөтөч өгөгдлийг хаяг (порт) тус бүрд тусад нь
хадгалдаг тул порт солигдвол өмнөх бүртгэл, ачаа харагдахгүй.

## Админы туршилтын бүртгэл

Утас `99000000`, нууц үг `admin123`. Өгөгдлийн сан анх үүсэхэд нэмэгдэнэ.

## Одоо бэлэн

- Системийн дүрэм (`lib/core/`): үнэ ба тариф, төлөвийн шилжилт, validator, эрхийн шалгалт
- Модель (`lib/models/`)
- SQLite схем, туршилтын админ (`lib/data/local/app_database.dart`)

## Нэмэлт сангууд

| Сан | Шалтгаан |
|---|---|
| `sqflite_common_ffi_web` | `sqflite` хөтөч дээр ажилладаггүй. SQLite-ийн WebAssembly хувилбар, өгөгдөл IndexedDB-д |
| `crypto` | Нууц үгийн PBKDF2 hash-д хэрэгтэй HMAC-SHA256 |

`web/sqlite3.wasm`, `web/sqflite_sw.js`-ийг `dart run sqflite_common_ffi_web:setup` үүсгэсэн.

## AI хэрэгслийн ашиглалт

Claude Code-оор код, тестийг бичүүлсэн. Дэлгэрэнгүйг ажлын төгсгөлд бичнэ.
