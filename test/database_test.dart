// SQLite хуулбарын схем: хүснэгт, холбоос, хязгаарлалт. Компьютер дээр ffi-ээр ажиллана.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/config.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/local/user_dao.dart';
import 'package:kargo/models/cargo_package.dart';
import 'package:kargo/models/package_details.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/models/status_entry.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart' show bat;

void main() {
  late Database db;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
  });
  tearDown(() => db.close());

  Future<int> addPackage(String ownerId, {String code = 'ABCD1234', Map<String, Object?>? extra}) =>
      db.insert('packages', {
        'track_code': code,
        'description': 'Гутал',
        'owner_id': ownerId,
        'status': 'registered',
        'created_at': 1,
        ...?extra,
      });

  PackageDetails details(String code, {List<StatusEntry>? history}) => (
        package: CargoPackage(
          trackCode: code,
          description: 'Гутал',
          ownerId: bat.id,
          ownerName: bat.name,
          ownerPhone: bat.phone,
          status: PackageStatus.registered,
          createdAt: DateTime(2026, 12, 26),
        ),
        history: history ?? [StatusEntry(PackageStatus.registered, DateTime(2026, 12, 26))],
      );

  test('эзэнгүй ачаа, давхар код, буруу төлөв, хэт их жинг сан өөрөө хүлээж авахгүй', () async {
    await UserDao(db).save(bat);
    final rejected = throwsA(isA<DatabaseException>());
    await expectLater(addPackage('unknown'), rejected);
    await expectLater(addPackage(bat.id, extra: {'status': 'lost'}), rejected);
    await expectLater(addPackage(bat.id, extra: {'weight_grams': 0}), rejected);
    await expectLater(addPackage(bat.id, extra: {'weight_grams': maxWeightGrams + 1}), rejected);
    await expectLater(addPackage(bat.id, extra: {'price': minPrice - 1}), rejected);
    await addPackage(bat.id, extra: {'weight_grams': maxWeightGrams, 'price': minPrice});
    await expectLater(addPackage(bat.id), rejected, reason: 'трак код давхардсан');
  });

  test('хэрэглэгчийг дахин хадгалахад ачаанууд нь устахгүй', () async {
    await PackageDao(db).save(details('ABCD1234'));
    await UserDao(db).save(bat);
    expect(await db.query('packages'), hasLength(1));
  });

  test('ачаа устахад түүх нь хамт устна', () async {
    final dao = PackageDao(db);
    await dao.save(details('ABCD1234'));
    await dao.remove('ABCD1234');
    expect(await db.query('status_history'), isEmpty);
  });

  test('хуулбар солих нь нэг transaction: дундаа тасарвал өмнөх нь хэвээр', () async {
    final dao = PackageDao(db);
    await dao.replaceAll([details('ABCD1234')]);
    // Нэг төлөв хоёр удаа орсон түүх PRIMARY KEY-г зөрчинө.
    final at = StatusEntry(PackageStatus.registered, DateTime(2026, 12, 26));
    await expectLater(
      dao.replaceAll([details('BCDE2345'), details('CDEF3456', history: [at, at])]),
      throwsA(isA<DatabaseException>()),
    );
    expect((await dao.search()).map((p) => p.trackCode), ['ABCD1234']);
  });

  test('хаагаад нээхэд өгөгдөл хэвээр', () async {
    final dir = await Directory.systemTemp.createTemp('kargo_test');
    addTearDown(() => dir.delete(recursive: true));
    final path = p.join(dir.path, 'kargo.db');

    final first = await openAppDatabase(factory: databaseFactoryFfi, path: path);
    await PackageDao(first).save(details('ABCD1234'));
    await first.close();

    final second = await openAppDatabase(factory: databaseFactoryFfi, path: path);
    addTearDown(second.close);
    expect((await PackageDao(second).find('ABCD1234'))?.history, hasLength(1));
  });
}
