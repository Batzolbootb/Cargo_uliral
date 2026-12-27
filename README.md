# Карго

Гадаадаас ирэх ачааг бүртгэж, явцыг нь хянах Flutter апп. Хэрэглэгч ачаагаа бүртгүүлж хянана,
админ бүх ачааг жинлэж, төлөвийг нь урагшлуулна.

| | |
|---|---|
| Оюутны код | `23B1NUM2025` |
| Тариф | 2500 + 100 × 5 = **3000₮/кг**, доод үнэ 3000₮ |
| Туршилтын админ | утас `99000000`, нууц үг `admin123` |

## Дэлгэцүүд

| Нэвтрэх | Хэрэглэгчийн нүүр | Дэлгэрэнгүй, түүх |
|---|---|---|
| ![Нэвтрэх](docs/screenshots/1_login.png) | ![Хэрэглэгчийн нүүр](docs/screenshots/2_customer_home.png) | ![Дэлгэрэнгүй](docs/screenshots/3_customer_detail.png) |

| Ачаа нэмэх | Админы нүүр | Жин, төлөв |
|---|---|---|
| ![Ачаа нэмэх](docs/screenshots/4_add_package.png) | ![Админы нүүр](docs/screenshots/5_admin_home.png) | ![Жин, төлөв](docs/screenshots/6_admin_package.png) |

Зурган дээрх нэр, ачаа нь жишээ өгөгдөл.

## Ажиллуулах

```bash
flutter pub get
flutter run -d chrome --web-port 5000   # хөтөч дээр
flutter run                             # Android утас, эмулятор дээр
flutter analyze
flutter test
flutter build apk --release             # build/app/outputs/flutter-apk/app-release.apk
```

Release APK-д `android/key.properties` дахь түлхүүрээр гарын үсэг зурна. Тэр файл, `.jks` хоёр
git-д ордоггүй; байхгүй компьютер дээр debug түлхүүрээр build хийгдэнэ.

Chrome-д `--web-port 5000`-ыг заавал өгнө: хөтөч нэвтрэлт, SQLite хуулбарыг хаяг (порт) тус
бүрд тусад нь хадгалдаг.

## Firebase

Төсөл: `cargo-ef512`. Rules, нэвтрэлтийн тохиргоог гаргах:

```bash
firebase deploy --only firestore,auth --project cargo-ef512
```

## Админы туршилтын бүртгэл

Утас `99000000`, нууц үг `admin123`. `cargo-ef512` төсөлд бэлэн үүссэн.

Аппаас админ үүсгэх боломжгүй (Security Rules татгалзана). Шинэ Firebase төсөлд ажиллуулбал
Console-д нэг удаа гараар үүсгэнэ:

1. Authentication → Users → Add user: `99000000@kargo.app`, `admin123`
2. Firestore → `users` → баримтын id нь дээрх хэрэглэгчийн UID; талбарууд (бүгд string):
   `name` = `Карго админ`, `phone` = `99000000`, `role` = `admin`

## Хийсэн зүйл

- Системийн дүрэм (`lib/core/`): үнэ ба тариф, төлөвийн шилжилт, validator, эрхийн шалгалт
- Модель (`lib/models/`)
- SQLite хуулбарын схем (`lib/data/local/app_database.dart`)
- Бүртгүүлэх, нэвтрэх, гарах — Firebase Auth (`lib/data/remote/auth_remote.dart`)
- Апп хаагаад нээхэд нэвтэрсэн хэвээр, интернэтгүй ч
- Роль тус бүрийн нүүр, router-ийн redirect хамгаалалт (`lib/router.dart`)
- Хэрэглэгч: өөрийн ачааны жагсаалт (трак код, төлөв, үнэ), олгогдоогүй ачааны нийт төлбөр
- Ачаа нэмэх, засах, устгах — зөвхөн «Бүртгүүлсэн» төлөвт, устгахын өмнө баталгаажуулна
- Дэлгэрэнгүй: жин, үнэ, төлөв тус бүрт орсон огноо (`status_history`)
- Админ: бүх ачаа эзний нэр, утастай; трак код, утсаар хайх, төлвөөр шүүх, төлөв тус бүрийн тоо
- Жин бүртгэхэд үнэ автоматаар бодогдоно — зөвхөн «Агуулахад ирсэн» төлөвт
- Төлөвийг нэг алхмаар урагшлуулах; төлөв ба түүх хамт бичигдэнэ
- Firestore-ийн Security Rules (`firestore.rules`): роль, жин, үнэ, төлөвийн шилжилтийг сервер талд хамгаална
- Бодит хугацааны шинэчлэл: өөр утаснаас орсон өөрчлөлт жагсаалт, дэлгэрэнгүйд өөрөө гарна
- Админы жагсаалт 20-оор хуудаслагдана
- Жагсаалт бүр ачаалж буй, алдаа, хоосон, өгөгдөлтэй төлөвтэй (`lib/providers/load_state.dart`)

## Өгөгдөл хаана хадгалагддаг вэ

- **Firebase Auth**: утас, нууц үг. Нууц үгийг Firebase hash-аар хадгална, апп хадгалахгүй.
- **Firestore**: үндсэн эх сурвалж. Бичих үйлдэл бүр transaction, эрхийг `firestore.rules` шалгана.
- **SQLite**: утсан дээрх хуулбар. Интернэтгүй үед эндээс харуулна; админы хайлт, шүүлт, тоог
  SQL-ээр гаргана. Гарахад цэвэрлэгдэнэ.

Трак код нь Firestore баримтын id тул давхардахгүй. Кодыг засвал ачаа шинээр бүртгэгдэж,
«Бүртгүүлсэн» огноо шинэчлэгдэнэ.

## Тест

`flutter test` — Firebase шаардахгүй, серверийг `test/fakes.dart` орлоно.

- Unit: үнэ, төлөвийн дүрэм, validator, эрхийн шалгалт, SQLite схем, repository, redirect
- Widget (`test/widget_test.dart`): нэвтрэх форм, ачаа нэмэх, устгах баталгаажуулалт, админы жин ба төлөв

## Хавтасны бүтэц

```
lib/
  core/        дүрэм, validator, тохиргоо
  models/      хэрэглэгч, ачаа, төлөв
  data/        repository; remote/ — Firebase, local/ — SQLite
  providers/   төлөв (ChangeNotifier)
  screens/     auth/, customer/, admin/
  widgets/     дахин ашиглах жижиг widget
  router.dart  замууд ба redirect
test/            unit, widget тест
docs/            дэлгэцийн зураг
firestore.rules  Firestore-ийн эрхийн дүрэм
firebase.json    rules, emulator-ийн тохиргоо
```

## Нэмэлт сангууд

| Сан | Шалтгаан |
|---|---|
| `sqflite_common_ffi_web` | `sqflite` хөтөч дээр ажилладаггүй. SQLite-ийн WebAssembly хувилбар, өгөгдөл IndexedDB-д |
| `firebase_core`, `firebase_auth` | Firebase холболт, нэвтрэлт |
| `cloud_firestore` | Админ, хэрэглэгч өөр утаснаас нэг өгөгдөл харна |

`web/sqlite3.wasm`, `web/sqflite_sw.js`-ийг `dart run sqflite_common_ffi_web:setup` үүсгэсэн.

## Хийж амжаагүй зүйл

- Нууц үг сэргээх боломж алга: нэвтрэх имэйл нь утаснаас үүсгэсэн, жинхэнэ шуудан биш.
- Интернэтгүй үед зөвхөн харна, бичих үйлдэл алдаа өгнө.
- Админы жагсаалт дэлгэцэд 20-оор гардаг ч хайлт, тоог утсан дээр бодохын тулд серверээс
  бүх ачааг татдаг.

## AI хэрэгслийн ашиглалт


- **Тест, баримт**: `test/`, энэ README, дэлгэцийн зургууд
