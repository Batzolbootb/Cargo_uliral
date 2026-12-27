import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../core/pricing.dart';
import '../core/status_rules.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/cargo_package.dart';
import '../models/package_details.dart';
import '../models/package_status.dart';
import 'local/package_dao.dart';
import 'remote/package_remote.dart';
import 'remote/remote_errors.dart';

/// Админы нүүрт: шүүсэн жагсаалтын эхний хэсэг, цааш үлдсэн эсэх, төлөв тус бүрийн нийт тоо.
typedef PackageOverview = ({
  List<CargoPackage> packages,
  bool hasMore,
  Map<PackageStatus, int> counts,
});

/// Ачааны үйлдлүүд. Firestore нь үндсэн эх сурвалж, SQLite нь утсан дээрх хуулбар:
///
///   унших   сервер → SQLite → дэлгэц; интернэтгүй бол SQLite-д байгаагаар
///   ажиглах серверт өөрчлөлт ороход SQLite шинэчлэгдэж, provider дахин уншина
///   бичих   зөвхөн сервер рүү; интернэтгүй бол алдаа
///
/// Эрх, дүрмийг дэлгэцээс үл хамааран ЭНД заавал шалгана. Сервер талд Security
/// Rules давхар шалгана.
class PackageRepository {
  PackageRepository(this._remote, this._dao);

  final PackageRemote _remote;
  final PackageDao _dao;

  /// Хэрэглэгч: өөрийн ачааг серверээс SQLite руу татна.
  Future<void> refreshMine(AppUser user) => _refresh(ownerId: user.id);

  Future<List<CargoPackage>> myPackages(AppUser user) => _dao.byOwner(user.id);

  /// Серверт өөрчлөлт орох бүрт хуулбарыг шинэчилж дохио өгнө. Админд бүх ачаа,
  /// хэрэглэгчид зөвхөн өөрийнх нь.
  Stream<void> changes(AppUser user) => _remote
      .watchAll(ownerId: canManagePackages(user) ? null : user.id)
      .asyncMap(_dao.replaceAll);

  /// Өөр хүний ачаанд «эрхгүй» биш «олдсонгүй» гэнэ: байгаа эсэхийг нь задруулахгүй.
  Future<PackageDetails> details(AppUser user, String trackCode) async {
    PackageDetails? details;
    try {
      details = await _remote.fetch(trackCode);
      if (details == null) {
        await _dao.remove(trackCode);
      } else {
        await _dao.save(details);
      }
    } on OfflineException {
      details = await _dao.find(trackCode);
    }
    if (details == null || !canViewPackage(user, details.package)) {
      throw const AppException('Ачаа олдсонгүй');
    }
    return details;
  }

  /// Зөвхөн SQLite хуулбараас; байхгүй бол null.
  Future<PackageDetails?> cachedDetails(AppUser user, String trackCode) async {
    final details = await _dao.find(trackCode);
    return details != null && canViewPackage(user, details.package) ? details : null;
  }

  /// Засах формд: эзэн нь биш эсвэл «Бүртгүүлсэн»-ээс гарсан бол алдаа.
  Future<CargoPackage> getForEdit(AppUser user, String trackCode) async {
    final package = (await details(user, trackCode)).package;
    if (!canModifyPackage(user, package)) {
      throw AppException(
          'Зөвхөн «${PackageStatus.registered.label}» төлөвтэй ачааг засах, устгах боломжтой');
    }
    return package;
  }

  Future<void> add(AppUser user, {required String trackCode, required String description}) async {
    if (!canAddPackage(user)) throw const _ForbiddenException();
    final input = _validated(trackCode, description);
    await _remote.create(user, trackCode: input.trackCode, description: input.description);
  }

  Future<void> edit(
    AppUser user,
    String oldTrackCode, {
    required String trackCode,
    required String description,
  }) async {
    await getForEdit(user, oldTrackCode);
    final input = _validated(trackCode, description);
    await _remote.edit(
      user,
      oldTrackCode,
      trackCode: input.trackCode,
      description: input.description,
    );
  }

  Future<void> delete(AppUser user, String trackCode) async {
    await getForEdit(user, trackCode);
    await _remote.delete(trackCode);
  }

  /// Админ: бүх ачааг серверээс SQLite руу татна.
  Future<void> refreshAll(AppUser user) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    await _refresh();
  }

  /// Админ: SQLite-аас [query]-г трак код, эзний утаснаас хайна — үсэг бүрд сервер
  /// рүү хандахгүй. Тоо нь хайлт, шүүлтээс хамаарахгүй, нийт хэдэн ачаа байгааг харуулна.
  Future<PackageOverview> overview(
    AppUser user, {
    String query = '',
    PackageStatus? status,
    int limit = 20,
  }) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    // Нэгийг илүү авч, цааш ачаа байгаа эсэхийг мэднэ.
    final found =
        await _dao.search(query: normalizeTrackCode(query), status: status, limit: limit + 1);
    return (
      packages: found.take(limit).toList(),
      hasMore: found.length > limit,
      counts: await _dao.countByStatus(),
    );
  }

  /// Админ: жин (кг, формд бичсэнээр нь) бүртгэнэ. Үнийг гаднаас авахгүй, энд бодно.
  Future<void> recordWeight(AppUser user, String trackCode, String weight) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    final package = (await details(user, trackCode)).package;
    final error = weighingError(package.status) ?? validateWeight(weight);
    if (error != null) throw AppException(error);
    final grams = parseWeightGrams(weight)!;
    await _remote.setWeight(trackCode, weightGrams: grams, price: calculatePrice(grams));
  }

  /// Админ: төлөвийг [to] руу шилжүүлнэ. Нэг алхмаас өөр бол transitionError-ийн алдаа.
  Future<void> changeStatus(AppUser user, String trackCode, PackageStatus to) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    final package = (await details(user, trackCode)).package;
    final error =
        transitionError(from: package.status, to: to, weightGrams: package.weightGrams);
    if (error != null) throw AppException(error);
    await _remote.setStatus(trackCode, from: package.status, to: to);
  }

  /// Интернэтгүй бол өмнөх хуулбар хэвээр үлдэнэ.
  Future<void> _refresh({String? ownerId}) async {
    try {
      await _dao.replaceAll(await _remote.fetchAll(ownerId: ownerId));
    } on OfflineException {
      return;
    }
  }

  /// Формын validator-ыг дахин ажиллуулна: UI-г тойрсон дуудлага ч буруу утга
  /// хадгалж чадахгүй. Трак кодыг том үсгээр хадгална.
  ({String trackCode, String description}) _validated(String trackCode, String description) {
    final error = validateTrackCode(trackCode) ?? validateDescription(description);
    if (error != null) throw AppException(error);
    return (trackCode: normalizeTrackCode(trackCode), description: description.trim());
  }
}

class _ForbiddenException extends AppException {
  const _ForbiddenException() : super('Энэ үйлдлийг хийх эрхгүй байна');
}
