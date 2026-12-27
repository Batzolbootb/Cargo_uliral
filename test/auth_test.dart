// Бүртгүүлэх, нэвтрэх, session ба router-ийн хамгаалалт.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/app_exception.dart';
import 'package:kargo/core/config.dart';
import 'package:kargo/data/auth_repository.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/local/user_dao.dart';
import 'package:kargo/data/package_repository.dart';
import 'package:kargo/data/remote/auth_remote.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/user_role.dart';
import 'package:kargo/router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart' show FakeAuthRemote, FakePackageRemote;

void main() {
  group('AuthRepository', () {
    late Database db;
    late FakeAuthRemote remote;
    late AuthRepository repo;

    setUpAll(sqfliteFfiInit);
    setUp(() async {
      db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
      remote = FakeAuthRemote();
      repo = AuthRepository(remote, UserDao(db));
    });
    tearDown(() => db.close());

    Future<AppUser> registerBat() =>
        repo.register(name: 'Бат', phone: '99112233', password: 'nuuts123');

    test('утаснаас нэвтрэх имэйл үүснэ', () {
      expect(loginEmail('99112233'), '99112233@kargo.app');
    });

    test('бүртгүүлсэн хүн customer, нууц үг утсанд хадгалагдахгүй', () async {
      final user = await registerBat();
      expect(user.role, UserRole.customer);
      final row = (await db.query('users')).single;
      expect(row.keys, unorderedEquals(['id', 'name', 'phone', 'role']));
      expect(row.values, isNot(contains('nuuts123')));
    });

    test('давхар утсаар бүртгүүлэхгүй', () async {
      await registerBat();
      await expectLater(
        repo.register(name: 'Дорж', phone: '99112233', password: 'onoo456'),
        throwsA(isA<PhoneTakenException>()),
      );
    });

    test('буруу нууц үг, бүртгэлгүй утас хоёр ижил мессежтэй', () async {
      await registerBat();
      await repo.logout();
      final wrong = throwsA(isA<AppException>()
          .having((e) => e.message, 'message', 'Утас эсвэл нууц үг буруу байна'));
      await expectLater(repo.login(phone: '99112233', password: 'buruu123'), wrong);
      await expectLater(repo.login(phone: '88000000', password: 'nuuts123'), wrong);
      expect(await repo.restore(), isNull);
    });

    test('апп дахин нээхэд нэвтэрсэн хэвээр — интернэтгүй ч, гарсны дараа үгүй', () async {
      final user = await registerBat();
      expect((await repo.restore())?.id, user.id);
      remote.offline = true;
      expect((await repo.restore())?.name, 'Бат');

      await repo.logout();
      expect(await repo.restore(), isNull);
    });

    test('серверээс устсан хэрэглэгчийн session цэвэрлэгдэнэ', () async {
      await registerBat();
      remote.deleteAccounts();
      expect(await repo.restore(), isNull);
      expect(remote.signedInId, isNull);
    });

    test('гарахад утсан дээрх ачааны хуулбар устна', () async {
      final user = await registerBat();
      final packages = PackageRepository(FakePackageRemote(), PackageDao(db));
      await packages.add(user, trackCode: 'ABCD1234', description: 'Гутал');
      await packages.refreshMine(user);
      expect(await packages.myPackages(user), hasLength(1));
      await repo.logout();
      expect(await db.query('packages'), isEmpty);
      expect(await db.query('status_history'), isEmpty);
    });
  });

  group('Router-ийн redirect', () {
    const customer = AppUser(id: 'bat', name: 'Бат', phone: '99112233', role: UserRole.customer);
    const admin = AppUser(id: 'admin', name: 'Админ', phone: '99000000', role: UserRole.admin);

    test('нэвтрээгүй бол зөвхөн нэвтрэх, бүртгүүлэх', () {
      expect(redirectFor(null, '/'), '/login');
      expect(redirectFor(null, '/admin'), '/login');
      expect(redirectFor(null, '/login'), isNull);
      expect(redirectFor(null, '/register'), isNull);
    });

    test('хэрэглэгч админы зам руу шууд очвол буцаана', () {
      expect(redirectFor(customer, '/'), isNull);
      expect(redirectFor(customer, '/admin'), '/');
      expect(redirectFor(customer, '/admin/anything'), '/');
      expect(redirectFor(customer, '/login'), '/');
    });

    test('админ өөрийн нүүрт', () {
      expect(redirectFor(admin, '/admin'), isNull);
      expect(redirectFor(admin, '/'), '/admin');
      expect(redirectFor(admin, '/register'), '/admin');
    });
  });
}
