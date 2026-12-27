// Хэрэглэгчийн ачаа: нэмэх, засах, устгах, зөвхөн өөрийнхөө, интернэтгүй үе.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/app_exception.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/package_repository.dart';
import 'package:kargo/data/remote/package_remote.dart';
import 'package:kargo/data/remote/remote_errors.dart';
import 'package:kargo/models/cargo_package.dart';
import 'package:kargo/models/package_details.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/providers/customer_packages_provider.dart';
import 'package:kargo/providers/load_state.dart';
import 'package:kargo/providers/package_detail_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fakes.dart';

void main() {
  late Database db;
  late FakePackageRemote remote;
  late PackageRepository repo;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await openAppDatabase(factory: databaseFactoryFfi, path: inMemoryDatabasePath);
    remote = FakePackageRemote();
    repo = PackageRepository(remote, PackageDao(db));
  });
  tearDown(() => db.close());

  Future<List<CargoPackage>> mine() async {
    await repo.refreshMine(bat);
    return repo.myPackages(bat);
  }

  final notFound =
      throwsA(isA<AppException>().having((e) => e.message, 'message', 'Ачаа олдсонгүй'));
  final taken = throwsA(isA<TrackCodeTakenException>());

  test('шинэ ачаа «Бүртгүүлсэн», том үсгээр, түүхэнд огноотой бичигдэнэ', () async {
    await repo.add(bat, trackCode: ' abcd1234 ', description: ' Гутал ');
    final package = (await mine()).single;
    expect(package.trackCode, 'ABCD1234');
    expect(package.description, 'Гутал');
    expect(package.status, PackageStatus.registered);
    expect(package.price, isNull);

    final history = (await repo.details(bat, 'ABCD1234')).history;
    expect(history.map((e) => (e.status, e.changedAt)), [(PackageStatus.registered, remote.now)]);
  });

  test('трак код системд давхардахгүй — өөр хэрэглэгчийнх ч', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    await expectLater(repo.add(dorj, trackCode: 'abcd1234', description: 'Цүнх'), taken);
  });

  test('UI-г тойрсон буруу утгыг repository ч хүлээж авахгүй', () async {
    final invalid = throwsA(isA<AppException>());
    await expectLater(repo.add(bat, trackCode: 'ABC-1234', description: 'Гутал'), invalid);
    await expectLater(repo.add(bat, trackCode: 'ABCD1234', description: '  '), invalid);
    await expectLater(repo.add(admin, trackCode: 'ABCD1234', description: 'Гутал'), invalid,
        reason: 'админ ачаа нэмэхгүй');
    expect(remote.docs, isEmpty);
  });

  test('хэрэглэгч зөвхөн өөрийн ачааг харна, шинэ нь эхэндээ', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    remote.now = remote.now.add(const Duration(hours: 1));
    await repo.add(bat, trackCode: 'BCDE2345', description: 'Гутал');
    await repo.add(dorj, trackCode: 'CDEF3456', description: 'Гутал');

    expect((await mine()).map((p) => p.trackCode), ['BCDE2345', 'ABCD1234']);
    await expectLater(repo.details(dorj, 'ABCD1234'), notFound);
    await expectLater(repo.details(bat, 'UNKNOWN99'), notFound);
    await expectLater(repo.delete(dorj, 'ABCD1234'), notFound);
  });

  test('засах, устгах: зөвхөн «Бүртгүүлсэн» төлөвт', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    await repo.edit(bat, 'ABCD1234', trackCode: 'abcd9999', description: 'Пүүз');
    final edited = (await mine()).single;
    expect((edited.trackCode, edited.description), ('ABCD9999', 'Пүүз'));

    await repo.changeStatus(admin, 'ABCD9999', PackageStatus.arrived);
    final rejected = throwsA(isA<AppException>());
    await expectLater(
        repo.edit(bat, 'ABCD9999', trackCode: 'ABCD1234', description: 'Гутал'), rejected);
    await expectLater(repo.delete(bat, 'ABCD9999'), rejected);
    expect(await mine(), hasLength(1));
  });

  test('засахад өөр ачааны кодтой давхардахгүй', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    await repo.add(bat, trackCode: 'BCDE2345', description: 'Гутал');
    await expectLater(
        repo.edit(bat, 'BCDE2345', trackCode: 'ABCD1234', description: 'Гутал'), taken);
  });

  test('устгасан ачаа хуулбараас ч алга болно', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    expect(await mine(), hasLength(1));
    await repo.delete(bat, 'ABCD1234');
    expect(await mine(), isEmpty);
    expect(await db.query('status_history'), isEmpty);
  });

  test('интернэтгүй: SQLite-аас харагдана, бичих үйлдэл алдаа өгнө', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    await mine();
    remote.offline = true;
    expect(await mine(), hasLength(1));
    expect((await repo.details(bat, 'ABCD1234')).history, hasLength(1));
    final offline = throwsA(isA<OfflineException>());
    await expectLater(repo.add(bat, trackCode: 'BCDE2345', description: 'Гутал'), offline);
    await expectLater(repo.delete(bat, 'ABCD1234'), offline);
  });

  test('админ төлөв солиход хэрэглэгчийн жагсаалт, дэлгэрэнгүй өөрөө шинэчлэгдэнэ', () async {
    await repo.add(bat, trackCode: 'ABCD1234', description: 'Гутал');
    final list = CustomerPackagesProvider(repo, bat);
    final detail = PackageDetailProvider(repo, bat, 'ABCD1234');
    addTearDown(list.dispose);
    addTearDown(detail.dispose);
    await list.load();
    await detail.load();

    await remote.setStatus('ABCD1234',
        from: PackageStatus.registered, to: PackageStatus.arrived);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((list.state as Loaded<List<CargoPackage>>).data.single.status, PackageStatus.arrived);
    expect((detail.state as Loaded<PackageDetails>).data.history, hasLength(2));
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
