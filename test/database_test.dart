// SQLite схем: хүснэгт, холбоос, хязгаарлалт. Компьютер дээр sqflite_common_ffi-ээр ажиллана.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/config.dart';
import 'package:kargo/core/password_hasher.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  Future<int> addUser(String phone) =>
      db.insert('users', {'name': 'Бат', 'phone': phone, 'role': 'customer'});

  Future<int> addPackage(int ownerId, {String code = 'ABCD1234', Map<String, Object?>? extra}) =>
      db.insert('packages', {
        'track_code': code,
        'description': 'Гутал',
        'owner_id': ownerId,
        'status': 'registered',
        'created_at': 1,
        'updated_at': 1,
        ...?extra,
      });

  test('анх үүсэхэд админ бэлэн, нууц үг нь зөвхөн hash', () async {
    final row = (await db.query('users')).single;
    expect(row['phone'], seedAdminPhone);
    expect(row['role'], 'admin');

    final hash = row['password_hash']! as String;
    expect(hash, isNot(contains('admin123')));
    expect(await const PasswordHasher().verify('admin123', hash), isTrue);
    expect(await const PasswordHasher().verify('admin124', hash), isFalse);
  });

  test('ижил нууц үг өөр hash өгнө (salt)', () async {
    const hasher = PasswordHasher(iterations: 10, background: false);
    final a = await hasher.hash('secret1');
    final b = await hasher.hash('secret1');
    expect(a, isNot(b));
    expect(await hasher.verify('secret1', a), isTrue);
    expect(await hasher.verify('secret1', b), isTrue);
  });

  test('утас, трак код давхардахгүй', () async {
    final id = await addUser('99112233');
    await addPackage(id);
    final unique = throwsA(
        isA<DatabaseException>().having((e) => e.isUniqueConstraintError(), 'unique', isTrue));
    await expectLater(addUser('99112233'), unique);
    await expectLater(addPackage(id), unique);
  });

  test('эзэнгүй ачаа, буруу төлөв, хэт их жинг сан өөрөө хүлээж авахгүй', () async {
    final id = await addUser('99112233');
    final rejected = throwsA(isA<DatabaseException>());
    await expectLater(addPackage(999), rejected);
    await expectLater(addPackage(id, extra: {'status': 'lost'}), rejected);
    await expectLater(addPackage(id, extra: {'weight_grams': 0}), rejected);
    await expectLater(addPackage(id, extra: {'weight_grams': maxWeightGrams + 1}), rejected);
    await expectLater(addPackage(id, extra: {'price': minPrice - 1}), rejected);
    await addPackage(id, extra: {'weight_grams': maxWeightGrams, 'price': minPrice});
  });

  test('ачаа устахад түүх нь хамт устна', () async {
    final id = await addPackage(await addUser('99112233'));
    await db.insert(
        'status_history', {'package_id': id, 'status': 'registered', 'changed_at': 1});
    await db.delete('packages', where: 'id = ?', whereArgs: [id]);
    expect(await db.query('status_history'), isEmpty);
  });

  test('хаагаад нээхэд өгөгдөл хэвээр, админ давхар нэмэгдэхгүй', () async {
    final dir = await Directory.systemTemp.createTemp('kargo_test');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'kargo.db');

    final first = await openAppDatabase(factory: databaseFactoryFfi, path: path);
    await first.insert('users', {'name': 'Бат', 'phone': '99112233', 'role': 'customer'});
    await first.close();

    final second = await openAppDatabase(factory: databaseFactoryFfi, path: path);
    addTearDown(second.close);
    final phones = (await second.query('users', orderBy: 'id')).map((r) => r['phone']);
    expect(phones, [seedAdminPhone, '99112233']);
  });
}
