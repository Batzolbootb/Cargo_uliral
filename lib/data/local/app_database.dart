import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/config.dart';
import '../../models/package_status.dart';
import '../../models/user_role.dart';

/// Firebase-ээс өмнөх `kargo.db`-ээс өөр нэр: хуучин файлыг хөндөхгүй.
const _dbName = 'kargo_cache.db';

/// Серверийн өгөгдлийн утсан дээрх хуулбар: интернэтгүй үед эндээс харуулна.
/// Хайлт, шүүлт, тоог мөн SQL-ээр эндээс гаргана.
/// Тестэд [factory]-д databaseFactoryFfi, [path]-д inMemoryDatabasePath өгнө.
///
///   users 1 ──< packages 1 ──< status_history
Future<Database> openAppDatabase({DatabaseFactory? factory, String? path}) async {
  final f = factory ?? databaseFactory;
  return f.openDatabase(
    path ?? p.join(await f.getDatabasesPath(), _dbName),
    options: OpenDatabaseOptions(
      version: 1,
      // SQLite-д FOREIGN KEY анхдагчаар унтраалттай — холболт бүрт асаана.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _create,
    ),
  );
}

Future<void> _create(Database db, int version) async {
  // CHECK-ийн жагсаалтыг enum-ээс гаргана: төлөв нэмэхэд хоёр газар засахгүй.
  final roles = UserRole.values.map((r) => "'${r.name}'").join(', ');
  final statuses = PackageStatus.values.map((s) => "'${s.name}'").join(', ');

  // id нь Firebase Auth-ийн uid. Нууц үг энд огт байхгүй. Утас давхардахгүйг
  // Firebase Auth хариуцна.
  await db.execute('''
    CREATE TABLE users(
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      phone TEXT NOT NULL,
      role TEXT NOT NULL CHECK (role IN ($roles))
    )''');

  // Жин граммаар, үнэ төгрөгөөр, огноо epoch миллисекундээр — бүгд бүхэл тоо.
  await db.execute('''
    CREATE TABLE packages(
      track_code TEXT PRIMARY KEY,
      description TEXT NOT NULL,
      owner_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      status TEXT NOT NULL CHECK (status IN ($statuses)),
      weight_grams INTEGER CHECK (weight_grams > 0 AND weight_grams <= $maxWeightGrams),
      price INTEGER CHECK (price >= $minPrice),
      created_at INTEGER NOT NULL
    )''');
  await db.execute('CREATE INDEX idx_packages_owner ON packages(owner_id)');
  await db.execute('CREATE INDEX idx_packages_status ON packages(status)');

  // Төлөв буцдаггүй тул ачаанд төлөв тус бүр нэг л удаа орно.
  await db.execute('''
    CREATE TABLE status_history(
      track_code TEXT NOT NULL REFERENCES packages(track_code) ON DELETE CASCADE,
      status TEXT NOT NULL CHECK (status IN ($statuses)),
      changed_at INTEGER NOT NULL,
      PRIMARY KEY (track_code, status)
    )''');
}
