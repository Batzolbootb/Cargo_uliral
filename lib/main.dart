import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'data/auth_repository.dart';
import 'data/local/app_database.dart';
import 'data/local/package_dao.dart';
import 'data/local/user_dao.dart';
import 'data/package_repository.dart';
import 'data/remote/auth_remote.dart';
import 'data/remote/package_remote.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  final firestore = FirebaseFirestore.instance;
  // Утсан дээрх хуулбарыг SQLite хариуцна: хоёр өөр кэш зөрөхөөс сэргийлнэ.
  firestore.settings = const Settings(persistenceEnabled: false);

  // sqflite хөтөч дээр ажилладаггүй тул Chrome-д SQLite-ийн WebAssembly хувилбарыг
  // (web/sqlite3.wasm, өгөгдөл IndexedDB-д) ашиглана. Android-д null → анхдагч sqflite.
  final db = await openAppDatabase(factory: kIsWeb ? databaseFactoryFfiWeb : null);

  final auth = AuthProvider(
    AuthRepository(FirebaseAuthRemote(FirebaseAuth.instance, firestore), UserDao(db)),
  );
  await auth.restore();

  runApp(KargoApp(
    auth: auth,
    packages: PackageRepository(FirestorePackageRemote(firestore), PackageDao(db)),
  ));
}
