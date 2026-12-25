// Хэрэглэгчийн ачаа: нэмэх, засах, устгах, зөвхөн өөрийнхөө, түүх.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/app_exception.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/local/user_dao.dart';
import 'package:kargo/data/package_repository.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/cargo_package.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/models/user_role.dart';
import 'package:kargo/providers/customer_packages_provider.dart';
import 'package:kargo/providers/load_state.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Database db;
  late PackageRepository repo;
  late AppUser bat;
  late AppUser dorj;
  late AppUser admin;
  final now = DateTime(2026, 12, 25, 10, 30);

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    final users = UserDao(db);
    bat = await users.insert(
        name: 'Бат', phone: '99112233', passwordHash: 'x', role: UserRole.customer);
    dorj = await users.insert(
        name: 'Дорж', phone: '88112233', passwordHash: 'x', role: UserRole.customer);
    admin = (await users.findById(1))!;
    repo = PackageRepository(PackageDao(db), now: () => now);
  });
  tearDown(() => db.close());

  Future<CargoPackage> addFor(AppUser user, String trackCode) async {
    await repo.add(user, trackCode: trackCode, description: 'Гутал');
    return (await repo.myPackages(user)).firstWhere((p) => p.trackCode == trackCode);
  }

  /// Админы хэсэг хараахан байхгүй тул төлвийг шууд SQL-ээр урагшлуулна.
  Future<void> setStatus(int id, PackageStatus status) =>
      db.update('packages', {'status': status.name}, where: 'id = ?', whereArgs: [id]);

  final notFound =
      throwsA(isA<AppException>().having((e) => e.message, 'message', 'Ачаа олдсонгүй'));

  test('шинэ ачаа «Бүртгүүлсэн», том үсгээр, түүхэнд огноотой бичигдэнэ', () async {
    await repo.add(bat, trackCode: ' abcd1234 ', description: ' Гутал ');
    final package = (await repo.myPackages(bat)).single;
    expect(package.trackCode, 'ABCD1234');
    expect(package.description, 'Гутал');
    expect(package.status, PackageStatus.registered);
    expect(package.price, isNull);

    final history = (await repo.details(bat, package.id)).history;
    expect(history.map((e) => (e.status, e.changedAt)), [(PackageStatus.registered, now)]);
  });

  test('трак код системд давхардахгүй — өөр хэрэглэгчийнх ч', () async {
    await addFor(bat, 'ABCD1234');
    await expectLater(
      repo.add(dorj, trackCode: 'abcd1234', description: 'Цүнх'),
      throwsA(isA<TrackCodeTakenException>()),
    );
  });

  test('UI-г тойрсон буруу утгыг repository ч хүлээж авахгүй', () async {
    final invalid = throwsA(isA<AppException>());
    await expectLater(repo.add(bat, trackCode: 'ABC-1234', description: 'Гутал'), invalid);
    await expectLater(repo.add(bat, trackCode: 'ABCD1234', description: '  '), invalid);
    await expectLater(repo.add(admin, trackCode: 'ABCD1234', description: 'Гутал'), invalid,
        reason: 'админ ачаа нэмэхгүй');
    expect(await db.query('packages'), isEmpty);
  });

  test('хэрэглэгч зөвхөн өөрийн ачааг харна', () async {
    final batPackage = await addFor(bat, 'ABCD1234');
    await addFor(bat, 'BCDE2345');
    await addFor(dorj, 'CDEF3456');

    expect((await repo.myPackages(bat)).map((p) => p.trackCode), ['BCDE2345', 'ABCD1234']);
    await expectLater(repo.details(dorj, batPackage.id), notFound);
    await expectLater(repo.details(bat, 999), notFound);
    await expectLater(repo.delete(dorj, batPackage.id), notFound);
  });

  test('засах, устгах: зөвхөн «Бүртгүүлсэн» төлөвт', () async {
    final package = await addFor(bat, 'ABCD1234');
    await repo.edit(bat, package.id, trackCode: 'abcd9999', description: 'Пүүз');
    final edited = await repo.get(bat, package.id);
    expect((edited.trackCode, edited.description), ('ABCD9999', 'Пүүз'));

    await setStatus(package.id, PackageStatus.arrived);
    final rejected = throwsA(isA<AppException>());
    await expectLater(
        repo.edit(bat, package.id, trackCode: 'ABCD1234', description: 'Гутал'), rejected);
    await expectLater(repo.delete(bat, package.id), rejected);
    expect(await repo.myPackages(bat), hasLength(1));
  });

  test('засахад өөр ачааны кодтой давхардахгүй', () async {
    await addFor(bat, 'ABCD1234');
    final second = await addFor(bat, 'BCDE2345');
    await expectLater(
      repo.edit(bat, second.id, trackCode: 'ABCD1234', description: 'Гутал'),
      throwsA(isA<TrackCodeTakenException>()),
    );
  });

  test('устгахад түүх нь хамт устна', () async {
    final package = await addFor(bat, 'ABCD1234');
    await repo.delete(bat, package.id);
    expect(await repo.myPackages(bat), isEmpty);
    expect(await db.query('status_history'), isEmpty);
  });

  test('provider: ачаална, алдааг мессежээр буцаана', () async {
    final provider = CustomerPackagesProvider(repo, bat);
    addTearDown(provider.dispose);
    expect(provider.state, isA<Loading<List<CargoPackage>>>());

    await provider.load();
    expect((provider.state as Loaded<List<CargoPackage>>).data, isEmpty);

    expect(await provider.add('ABCD1234', 'Гутал'), isNull);
    expect((provider.state as Loaded<List<CargoPackage>>).data, hasLength(1));
    expect(await provider.add('abcd1234', 'Цүнх'), 'Энэ трак код бүртгэлтэй байна');
    expect(provider.isSaving, isFalse);
  });
}
