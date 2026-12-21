import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'data/local/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // sqflite хөтөч дээр ажилладаггүй тул Chrome-д SQLite-ийн WebAssembly хувилбарыг
  // (web/sqlite3.wasm, өгөгдөл IndexedDB-д) ашиглана. Android-д null → анхдагч sqflite.
  await openAppDatabase(factory: kIsWeb ? databaseFactoryFfiWeb : null);
  runApp(const KargoApp());
}

/// Түр нүүр. Нэвтрэх дэлгэц, router дараагийн алхамд нэмэгдэнэ.
class KargoApp extends StatelessWidget {
  const KargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Карго',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: Scaffold(
        appBar: AppBar(title: const Text('Карго')),
        body: const Center(child: Text('Удахгүй')),
      ),
    );
  }
}
