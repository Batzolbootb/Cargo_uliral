import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../core/config.dart';
import '../../models/package_status.dart';
import '../../models/user_role.dart';

const _dbName = 'kargo.db';

/// SQLite өгөгдлийн сан нээнэ. Анх үүсэхэд хүснэгтүүд ба туршилтын админыг нэмнэ.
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

  // password_hash null — өөр төхөөрөмжид бүртгүүлсэн эзэн: энд нэвтэрч
  // байгаагүй тул нууц үгийн hash нь байхгүй. cloud_uid — Firebase-ийн uid.
  await db.execute('''
    CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT NOT NULL UNIQUE,
      password_hash TEXT,
      role TEXT NOT NULL CHECK (role IN ($roles)),
      cloud_uid TEXT UNIQUE
    )''');

  // Жин граммаар, үнэ төгрөгөөр, огноо epoch миллисекундээр — бүгд бүхэл тоо.
  await db.execute('''
    CREATE TABLE packages(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      track_code TEXT NOT NULL UNIQUE,
      description TEXT NOT NULL,
      owner_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      status TEXT NOT NULL CHECK (status IN ($statuses)),
      weight_grams INTEGER CHECK (weight_grams > 0 AND weight_grams <= $maxWeightGrams),
      price INTEGER CHECK (price >= $minPrice),
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    )''');
  await db.execute('CREATE INDEX idx_packages_owner ON packages(owner_id)');
  await db.execute('CREATE INDEX idx_packages_status ON packages(status)');

  // UNIQUE(package_id, status): төлөв буцдаггүй тул тус бүрд нэг л удаа орно.
  await db.execute('''
    CREATE TABLE status_history(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      package_id INTEGER NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
      status TEXT NOT NULL CHECK (status IN ($statuses)),
      changed_at INTEGER NOT NULL,
      UNIQUE (package_id, status)
    )''');

  await db.insert('users', {
    'name': seedAdminName,
    'phone': seedAdminPhone,
    'password_hash': seedAdminPasswordHash,
    'role': UserRole.admin.name,
  });
}
