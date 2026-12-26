import '../core/app_exception.dart';
import '../core/permissions.dart';
import '../core/pricing.dart';
import '../core/status_rules.dart';
import '../core/validators.dart';
import '../models/app_user.dart';
import '../models/cargo_package.dart';
import '../models/package_status.dart';
import '../models/status_entry.dart';
import 'local/package_dao.dart';

/// Дэлгэрэнгүй дэлгэцэд: ачаа ба төлөвийн түүх.
typedef PackageDetails = ({CargoPackage package, List<StatusEntry> history});

/// Админы нүүрт: шүүсэн жагсаалт ба төлөв тус бүрийн нийт тоо.
typedef PackageOverview = ({List<CargoPackage> packages, Map<PackageStatus, int> counts});

/// Ачааны үйлдлүүд. Эрх, дүрмийг дэлгэцээс үл хамааран ЭНД заавал шалгана:
/// товч нуугдсан ч хаягаар шууд орсон хүн өөр хүний ачааг хөндөж чадахгүй.
class PackageRepository {
  /// Тестэд [now]-д тогтмол цаг өгнө.
  PackageRepository(this._dao, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final PackageDao _dao;
  final DateTime Function() _now;

  Future<List<CargoPackage>> myPackages(AppUser user) => _dao.byOwner(user.id);

  /// Өөр хүний ачаанд «эрхгүй» биш «олдсонгүй» гэнэ: байгаа эсэхийг нь задруулахгүй.
  Future<CargoPackage> get(AppUser user, int id) async {
    final package = await _dao.byId(id);
    if (package == null || !canViewPackage(user, package)) {
      throw const AppException('Ачаа олдсонгүй');
    }
    return package;
  }

  Future<PackageDetails> details(AppUser user, int id) async {
    final package = await get(user, id);
    return (package: package, history: await _dao.historyOf(id));
  }

  /// Засах формд: эзэн нь биш эсвэл «Бүртгүүлсэн»-ээс гарсан бол алдаа.
  Future<CargoPackage> getForEdit(AppUser user, int id) async {
    final package = await get(user, id);
    if (!canModifyPackage(user, package)) {
      throw AppException(
          'Зөвхөн «${PackageStatus.registered.label}» төлөвтэй ачааг засах, устгах боломжтой');
    }
    return package;
  }

  Future<void> add(AppUser user, {required String trackCode, required String description}) async {
    if (!canAddPackage(user)) throw const _ForbiddenException();
    final input = _validated(trackCode, description);
    await _dao.insert(
      ownerId: user.id,
      trackCode: input.trackCode,
      description: input.description,
      at: _now(),
    );
  }

  Future<void> edit(
    AppUser user,
    int id, {
    required String trackCode,
    required String description,
  }) async {
    await getForEdit(user, id);
    final input = _validated(trackCode, description);
    await _dao.updateInfo(
      id,
      trackCode: input.trackCode,
      description: input.description,
      at: _now(),
    );
  }

  Future<void> delete(AppUser user, int id) async {
    await getForEdit(user, id);
    await _dao.delete(id);
  }

  /// Админ: бүх ачаа. [query]-г трак код, эзний утаснаас хайна. Тоо нь хайлт,
  /// шүүлтээс хамаарахгүй — системд нийт хэдэн ачаа байгааг харуулна.
  Future<PackageOverview> overview(
    AppUser user, {
    String query = '',
    PackageStatus? status,
  }) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    return (
      packages: await _dao.search(query: normalizeTrackCode(query), status: status),
      counts: await _dao.countByStatus(),
    );
  }

  /// Админ: жин (кг, формд бичсэнээр нь) бүртгэнэ. Үнийг гаднаас авахгүй, энд бодно.
  Future<void> recordWeight(AppUser user, int id, String weight) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    final package = await get(user, id);
    final error = weighingError(package.status) ?? validateWeight(weight);
    if (error != null) throw AppException(error);
    final grams = parseWeightGrams(weight)!;
    await _dao.updateWeight(id, weightGrams: grams, price: calculatePrice(grams), at: _now());
  }

  /// Админ: төлөвийг [to] руу шилжүүлнэ. Нэг алхмаас өөр бол transitionError-ийн алдаа.
  Future<void> changeStatus(AppUser user, int id, PackageStatus to) async {
    if (!canManagePackages(user)) throw const _ForbiddenException();
    final package = await get(user, id);
    final error =
        transitionError(from: package.status, to: to, weightGrams: package.weightGrams);
    if (error != null) throw AppException(error);
    await _dao.updateStatus(id, from: package.status, to: to, at: _now());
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
