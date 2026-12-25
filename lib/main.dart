import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'data/auth_repository.dart';
import 'data/local/app_database.dart';
import 'data/local/package_dao.dart';
import 'data/local/session_storage.dart';
import 'data/local/user_dao.dart';
import 'data/package_repository.dart';
import 'providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // sqflite хөтөч дээр ажилладаггүй тул Chrome-д SQLite-ийн WebAssembly хувилбарыг
  // (web/sqlite3.wasm, өгөгдөл IndexedDB-д) ашиглана. Android-д null → анхдагч sqflite.
  final db = await openAppDatabase(factory: kIsWeb ? databaseFactoryFfiWeb : null);

  final auth = AuthProvider(AuthRepository(UserDao(db), const SecureSessionStorage()));
  await auth.restore();

  runApp(KargoApp(auth: auth, packages: PackageRepository(PackageDao(db))));
}
