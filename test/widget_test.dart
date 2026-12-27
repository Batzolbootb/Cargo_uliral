// Дэлгэцүүд бүтэн аппаараа: форм, router, provider, SQLite хамт. Сервер нь fakes.dart-ынх.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/app.dart';
import 'package:kargo/data/auth_repository.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/local/user_dao.dart';
import 'package:kargo/data/package_repository.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/providers/auth_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart';

void main() {
  late Database db;
  late FakePackageRemote remote;

  setUpAll(sqfliteFfiInit);

  /// SQLite жинхэнэ async ажилладаг тул хариуг нь runAsync дотор хүлээнэ:
  /// widget тестийн цаг зөвхөн pump-аар урагшилдаг.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// [user] null бол нэвтрээгүй байдлаар нээнэ.
  Future<void> openApp(WidgetTester tester, {AppUser? user}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1000);
    addTearDown(tester.view.reset);
    final app = await tester.runAsync(() async {
      db = await openAppDatabase(factory: databaseFactoryFfiNoIsolate, path: inMemoryDatabasePath);
      remote = FakePackageRemote();
      await remote.create(bat, trackCode: 'ABCD1234', description: 'Гутал');
      await remote.create(dorj, trackCode: 'WXYZ9876', description: 'Цүнх');
      final auth = AuthProvider(AuthRepository(FakeAuthRemote(user), UserDao(db)));
      await auth.restore();
      return KargoApp(auth: auth, packages: PackageRepository(remote, PackageDao(db)));
    });
    addTearDown(() => db.close());
    await tester.pumpWidget(app!);
    await settle(tester);
  }

  testWidgets('нэвтрэх форм: хоосон, буруу утас, буруу нууц үгийн алдаа', (tester) async {
    await openApp(tester);
    final submit = find.widgetWithText(FilledButton, 'Нэвтрэх');
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Утасны дугаараа оруулна уу'), findsOneWidget);
    expect(find.text('Нууц үгээ оруулна уу'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Утас'), '12345678');
    await tester.enterText(find.widgetWithText(TextFormField, 'Нууц үг'), 'buruu123');
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Утас 8 оронтой, 6–9-өөр эхэлнэ'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Утас'), '99112233');
    await tester.tap(submit);
    await settle(tester);
    expect(find.text('Утас эсвэл нууц үг буруу байна'), findsOneWidget);
  });

  testWidgets('хэрэглэгч зөвхөн өөрийн ачааг хараад шинээр нэмнэ', (tester) async {
    await openApp(tester, user: bat);
    expect(find.text('ABCD1234'), findsOneWidget);
    expect(find.text('WXYZ9876'), findsNothing);

    await tester.tap(find.text('Ачаа нэмэх'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Трак код'), 'newcode1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Барааны тайлбар'), 'Ном');
    await tester.tap(find.widgetWithText(FilledButton, 'Бүртгүүлэх'));
    await settle(tester);
    expect(find.text('Миний ачаа'), findsOneWidget);
    expect(find.text('NEWCODE1'), findsOneWidget);
  });

  testWidgets('устгахын өмнө асууна, «Болих» дарвал ачаа үлдэнэ', (tester) async {
    await openApp(tester, user: bat);
    await tester.tap(find.text('ABCD1234'));
    await settle(tester);

    await tester.tap(find.text('Устгах'));
    await settle(tester);
    await tester.tap(find.text('Болих'));
    await settle(tester);
    expect(remote.docs, contains('ABCD1234'));

    await tester.tap(find.text('Устгах'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Устгах').last);
    await settle(tester);
    expect(remote.docs, isNot(contains('ABCD1234')));
    expect(find.text('Ачаа алга'), findsOneWidget);
  });

  testWidgets('админ: хайж, жинлэж, төлөв урагшлуулна', (tester) async {
    await openApp(tester, user: admin);
    expect(find.text('Бүгд · 2'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '9911');
    await settle(tester);
    expect(find.text('WXYZ9876'), findsNothing);
    await tester.tap(find.text('ABCD1234'));
    await settle(tester);

    Future<void> advanceTo(String label) async {
      await tester.tap(find.text('«$label» болгох'));
      await settle(tester);
      await tester.tap(find.text('Тийм'));
      await settle(tester);
    }

    await advanceTo('Агуулахад ирсэн');
    expect(find.text('Эхлээд ачааны жинг бүртгэнэ үү'), findsOneWidget);

    // Буруу жингийн алдаа засмагц арилж, үнэ шууд харагдана.
    final weight = find.widgetWithText(TextFormField, 'Жин');
    await tester.enterText(weight, '0');
    await tester.tap(find.text('Жин хадгалах'));
    await tester.pump();
    expect(find.text('Жин 0-ээс их байна'), findsOneWidget);
    await tester.enterText(weight, '2.5');
    await tester.pump();
    expect(find.text('Үнэ: 7,500₮'), findsOneWidget);
    await tester.tap(find.text('Жин хадгалах'));
    await settle(tester);

    await advanceTo('Тээвэрлэж байна');
    expect(find.text('Жин хадгалах'), findsNothing, reason: 'жинг дахин засахгүй');
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    expect(find.text('Тээвэрлэж байна · 1'), findsOneWidget);
  });
}
