// Бүртгүүлэх, нэвтрэх, session ба router-ийн хамгаалалт.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/app_exception.dart';
import 'package:kargo/core/config.dart';
import 'package:kargo/core/password_hasher.dart';
import 'package:kargo/data/auth_repository.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/session_storage.dart';
import 'package:kargo/data/local/user_dao.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/user_role.dart';
import 'package:kargo/router.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('AuthRepository', () {
    late Database db;
    late MemorySessionStorage session;
    late AuthRepository repo;

    setUpAll(sqfliteFfiInit);
    setUp(() async {
      db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
      session = MemorySessionStorage();
      // Цөөн давталт, үндсэн thread дээр: тест хурдан ажиллана.
      repo = AuthRepository(UserDao(db), session,
          hasher: const PasswordHasher(iterations: 1000, background: false));
    });
    tearDown(() => db.close());

    Future<AppUser> registerBat() =>
        repo.register(name: 'Бат', phone: '99112233', password: 'nuuts123');

    test('бүртгүүлсэн хүн customer, нууц үг нь hash, шууд нэвтэрсэн', () async {
      final user = await registerBat();
      expect(user.role, UserRole.customer);
      expect(await session.read(), user.id);

      final hash = (await db.query('users', where: 'id = ?', whereArgs: [user.id]))
          .single['password_hash']! as String;
      expect(hash, startsWith(r'pbkdf2$'));
      expect(hash, isNot(contains('nuuts123')));
    });

    test('давхар утсаар бүртгүүлэхгүй', () async {
      await registerBat();
      await expectLater(
        repo.register(name: 'Дорж', phone: '99112233', password: 'onoo456'),
        throwsA(isA<PhoneTakenException>()),
      );
      await expectLater(
        repo.register(name: 'Хуурамч', phone: seedAdminPhone, password: 'onoo456'),
        throwsA(isA<PhoneTakenException>()),
        reason: 'админы утсаар ч бүртгүүлж болохгүй',
      );
    });

    test('буруу нууц үг, бүртгэлгүй утас хоёр ижил мессежтэй', () async {
      await registerBat();
      await session.clear();
      final wrong = throwsA(isA<AppException>()
          .having((e) => e.message, 'message', 'Утас эсвэл нууц үг буруу байна'));
      await expectLater(repo.login(phone: '99112233', password: 'buruu123'), wrong);
      await expectLater(repo.login(phone: '88000000', password: 'nuuts123'), wrong);
      expect(await session.read(), isNull);
    });

    test('туршилтын админ README-д бичсэн нууц үгээр нэвтэрнэ', () async {
      final admin = await repo.login(phone: seedAdminPhone, password: 'admin123');
      expect(admin.role, UserRole.admin);
    });

    test('апп дахин нээхэд нэвтэрсэн хэвээр, гарсны дараа үгүй', () async {
      final user = await registerBat();
      expect((await repo.restore())?.id, user.id);

      await repo.logout();
      expect(await repo.restore(), isNull);

      await repo.login(phone: '99112233', password: 'nuuts123');
      expect((await repo.restore())?.id, user.id);
    });
  });

  group('Router-ийн redirect', () {
    const customer = AppUser(id: 2, name: 'Бат', phone: '99112233', role: UserRole.customer);
    const admin = AppUser(id: 1, name: 'Админ', phone: '99000000', role: UserRole.admin);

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
