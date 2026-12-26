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
- Бүртгүүлэх, нэвтрэх, гарах. Нууц үгийг PBKDF2 hash-аар хадгална.
- Апп хаагаад нээхэд нэвтэрсэн хэвээр (`lib/data/local/session_storage.dart`)
- Роль тус бүрийн нүүр, router-ийн redirect хамгаалалт (`lib/router.dart`)
- Хэрэглэгч: өөрийн ачааны жагсаалт (трак код, төлөв, үнэ), олгогдоогүй ачааны нийт төлбөр
- Ачаа нэмэх, засах, устгах — зөвхөн «Бүртгүүлсэн» төлөвт, устгахын өмнө баталгаажуулна
- Дэлгэрэнгүй: жин, үнэ, төлөв тус бүрт орсон огноо (`status_history`)
- Админ: бүх ачаа эзний нэр, утастай; трак код, утсаар хайх, төлвөөр шүүх, төлөв тус бүрийн тоо
- Жин бүртгэхэд үнэ автоматаар бодогдоно — зөвхөн «Агуулахад ирсэн» төлөвт
- Төлөвийг нэг алхмаар урагшлуулах; төлөв ба түүх нэг transaction-д бичигдэнэ
- Firestore-ийн Security Rules (`firestore.rules`): роль, жин, үнэ, төлөвийн шилжилтийг сервер талд хамгаална
- Жагсаалт бүр ачаалж буй, алдаа, хоосон, өгөгдөлтэй төлөвтэй (`lib/providers/load_state.dart`)

## Хараахан хийгээгүй

- Апп Firebase-тэй холбогдоогүй, өгөгдөл зөвхөн SQLite-д байна. `firestore.rules`-ийг Firestore
  emulator дээр шалгасан, үүлэнд deploy хийгээгүй.

## Хавтасны бүтэц

```
lib/
  core/        дүрэм, validator, тохиргоо, нууц үгийн hash
  models/      хэрэглэгч, ачаа, төлөв
  data/        repository; local/ — SQLite, session
  providers/   төлөв (ChangeNotifier)
  screens/     auth/, customer/, admin/
  widgets/     дахин ашиглах жижиг widget
  router.dart  замууд ба redirect
firestore.rules  Firestore-ийн эрхийн дүрэм
firebase.json    rules, emulator-ийн тохиргоо
```

## Нэмэлт сангууд

| Сан | Шалтгаан |
|---|---|
| `sqflite_common_ffi_web` | `sqflite` хөтөч дээр ажилладаггүй. SQLite-ийн WebAssembly хувилбар, өгөгдөл IndexedDB-д |
| `crypto` | Нууц үгийн PBKDF2 hash-д HMAC-SHA256 хэрэгтэй, Dart-д бэлэн байхгүй |
| `flutter_secure_storage` | Нэвтэрсэн хэрэглэгчийн id-г шифрлэж хадгална. Ил хадгалбал id-г сольж өөр хүнээр нэвтэрч болно |

`web/sqlite3.wasm`, `web/sqflite_sw.js`-ийг `dart run sqflite_common_ffi_web:setup` үүсгэсэн.

## AI хэрэгслийн ашиглалт

Claude Code-оор код, тестийг бичүүлсэн. Дэлгэрэнгүйг ажлын төгсгөлд бичнэ.
