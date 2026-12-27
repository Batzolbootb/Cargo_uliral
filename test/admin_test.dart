// Админ: бүх ачаа, хайлт, шүүлт, тоо, жин ба үнэ, төлөвийн шилжилт.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/app_exception.dart';
import 'package:kargo/core/pricing.dart';
import 'package:kargo/data/local/app_database.dart';
import 'package:kargo/data/local/package_dao.dart';
import 'package:kargo/data/package_repository.dart';
import 'package:kargo/data/remote/remote_errors.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/providers/admin_packages_provider.dart';
import 'package:kargo/providers/load_state.dart';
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

  /// Дараагийн ачаа бүр 1 минутын дараа: дараалал тодорхой байна.
  Future<String> addFor(AppUser user, String trackCode) async {
    await repo.add(user, trackCode: trackCode, description: 'Гутал');
    remote.now = remote.now.add(const Duration(minutes: 1));
    return trackCode;
  }

  Future<PackageOverview> overview({String query = '', PackageStatus? status}) async {
    await repo.refreshAll(admin);
    return repo.overview(admin, query: query, status: status);
  }

  Matcher failsWith(String message) =>
      throwsA(isA<AppException>().having((e) => e.message, 'message', message));

  Future<List<String>> codes({String query = '', PackageStatus? status}) async =>
      (await overview(query: query, status: status))
          .packages
          .map((p) => p.trackCode)
          .toList();

  test('бүх ачааг эзний нэр, утастай харна', () async {
    await addFor(bat, 'ABCD1234');
    await addFor(dorj, 'WXYZ9876');
    final all = (await overview()).packages;
    expect(all.map((p) => (p.trackCode, p.ownerName, p.ownerPhone)), [
      ('WXYZ9876', 'Дорж', '88445566'),
      ('ABCD1234', 'Бат', '99112233'),
    ]);
  });

  test('трак код, эзний утасны хэсгээр хайж, төлвөөр шүүнэ', () async {
    final first = await addFor(bat, 'ABCD1234');
    await addFor(bat, 'BCDE2345');
    await addFor(dorj, 'WXYZ9876');
    await repo.changeStatus(admin, first, PackageStatus.arrived);

    expect(await codes(query: ' abcd '), ['ABCD1234'], reason: 'жижиг үсэг, зай');
    expect(await codes(query: '9911'), ['BCDE2345', 'ABCD1234'], reason: 'утас');
    expect(await codes(query: '9911', status: PackageStatus.arrived), ['ABCD1234']);
    expect(await codes(status: PackageStatus.registered), ['WXYZ9876', 'BCDE2345']);
    expect(await codes(query: '%'), isEmpty, reason: '% тусгай тэмдэгт биш');
    expect(await codes(query: "' OR 1=1 --"), isEmpty, reason: 'SQL injection');
  });

  test('төлөв тус бүрийн тоо: хоосон нь 0, хайлтаас хамаарахгүй', () async {
    final id = await addFor(bat, 'ABCD1234');
    await addFor(dorj, 'WXYZ9876');
    await repo.changeStatus(admin, id, PackageStatus.arrived);
    final result = await overview(query: 'ABCD');
    expect(result.packages, hasLength(1));
    expect(result.counts, {
      PackageStatus.registered: 1,
      PackageStatus.arrived: 1,
      PackageStatus.shipping: 0,
      PackageStatus.inUb: 0,
      PackageStatus.delivered: 0,
    });
  });

  test('жин бүртгэхэд үнэ бодогдоно, «Агуулахад ирсэн» үед засаж болно', () async {
    final id = await addFor(bat, 'ABCD1234');
    await expectLater(repo.recordWeight(admin, id, '2.5'),
        failsWith('Жинг зөвхөн «Агуулахад ирсэн» төлөвт бүртгэнэ'));

    await repo.changeStatus(admin, id, PackageStatus.arrived);
    await expectLater(repo.recordWeight(admin, id, '0'), failsWith('Жин 0-ээс их байна'));
    await expectLater(
        repo.recordWeight(admin, id, '1000.001'), failsWith('Жин 1000 кг-аас хэтрэхгүй'));

    await repo.recordWeight(admin, id, '0,5');
    expect((await repo.details(bat, id)).package.price, 3000, reason: 'доод үнэ');
    await repo.recordWeight(admin, id, '2.5');
    final weighed = (await repo.details(bat, id)).package;
    expect((weighed.weightGrams, weighed.price), (2500, calculatePrice(2500)));

    await repo.changeStatus(admin, id, PackageStatus.shipping);
    await expectLater(repo.recordWeight(admin, id, '3'), throwsA(isA<AppException>()));
  });

  test('бүртгүүлснээс олгох хүртэл: шат бүр түүхэнд огноотой', () async {
    final id = await addFor(bat, 'ABCD1234');
    remote.now = DateTime(2026, 12, 26, 10);
    for (final status in PackageStatus.values.skip(1)) {
      remote.now = remote.now.add(const Duration(days: 1));
      if (status == PackageStatus.shipping) await repo.recordWeight(admin, id, '2');
      await repo.changeStatus(admin, id, status);
    }
    final details = await repo.details(bat, id);
    expect(details.package.status, PackageStatus.delivered);
    expect(details.history.skip(1).map((e) => (e.status, e.changedAt)), [
      for (final (i, status) in PackageStatus.values.skip(1).indexed)
        (status, DateTime(2026, 12, 27 + i, 10)),
    ]);
  });

  test('алгасах, буцаах, жингүй тээвэрлэх боломжгүй, төлөв ба түүх хэвээр', () async {
    final id = await addFor(bat, 'ABCD1234');
    const oneStep = 'Төлөвийг зөвхөн нэг алхам урагшлуулна';
    await expectLater(
        repo.changeStatus(admin, id, PackageStatus.shipping), failsWith(oneStep));
    await repo.changeStatus(admin, id, PackageStatus.arrived);
    await expectLater(
        repo.changeStatus(admin, id, PackageStatus.registered), failsWith(oneStep));
    await expectLater(repo.changeStatus(admin, id, PackageStatus.shipping),
        failsWith('Эхлээд ачааны жинг бүртгэнэ үү'));

    final details = await repo.details(admin, id);
    expect(details.package.status, PackageStatus.arrived);
    expect(details.history, hasLength(2));
  });

  test('интернэтгүй үед хайлт, тоо хуулбараас ажиллана', () async {
    await addFor(bat, 'ABCD1234');
    await repo.refreshAll(admin);
    remote.offline = true;
    expect(await codes(query: 'ABCD'), ['ABCD1234']);
    await expectLater(repo.changeStatus(admin, 'ABCD1234', PackageStatus.arrived),
        throwsA(isA<OfflineException>()));
  });

  test('хэрэглэгч админы үйлдлийг repository-оор ч хийж чадахгүй', () async {
    final id = await addFor(bat, 'ABCD1234');
    final forbidden = failsWith('Энэ үйлдлийг хийх эрхгүй байна');
    await expectLater(repo.refreshAll(bat), forbidden);
    await expectLater(repo.overview(bat), forbidden);
    await expectLater(repo.changeStatus(bat, id, PackageStatus.arrived), forbidden);
    await expectLater(repo.recordWeight(bat, id, '2'), forbidden);
  });

  test('жагсаалт 20-оор хуудаслагдана, шүүлт солиход эхнээсээ', () async {
    for (var i = 10; i < 35; i++) {
      await addFor(bat, 'ABCDEF$i');
    }
    final provider = AdminPackagesProvider(repo, admin);
    addTearDown(provider.dispose);
    PackageOverview data() => (provider.state as Loaded<PackageOverview>).data;

    await provider.load();
    expect((data().packages.length, data().hasMore), (20, true));
    expect(data().counts[PackageStatus.registered], 25, reason: 'тоо нь бүх ачаагаар');
    await provider.loadMore();
    expect((data().packages.length, data().hasMore), (25, false));
    await provider.filterBy(PackageStatus.registered);
    expect(data().packages, hasLength(20));
  });

  test('шинэ ачаа бүртгэгдэхэд админы жагсаалт өөрөө шинэчлэгдэнэ', () async {
    final provider = AdminPackagesProvider(repo, admin);
    addTearDown(provider.dispose);
    await provider.load();
    await addFor(bat, 'ABCD1234');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect((provider.state as Loaded<PackageOverview>).data.packages, hasLength(1));
  });

  test('provider: зэрэг явсан хайлтаас сүүлийнх нь үлдэнэ, алдааг мессежээр буцаана', () async {
    final id = await addFor(bat, 'ABCD1234');
    await addFor(dorj, 'WXYZ9876');
    final provider = AdminPackagesProvider(repo, admin);
    addTearDown(provider.dispose);
    List<String> shown() => (provider.state as Loaded<PackageOverview>)
        .data
        .packages
        .map((p) => p.trackCode)
        .toList();

    await provider.load();
    await Future.wait([provider.search('ABCD'), provider.search('WXYZ')]);
    expect(shown(), ['WXYZ9876']);
    expect(provider.isFiltered, isTrue);

    await provider.search('');
    expect(await provider.changeStatus(id, PackageStatus.arrived), isNull);
    expect((provider.state as Loaded<PackageOverview>).data.counts[PackageStatus.arrived], 1);
    expect(await provider.changeStatus(id, PackageStatus.shipping),
        'Эхлээд ачааны жинг бүртгэнэ үү');
    expect(provider.isSaving, isFalse);
  });
}
