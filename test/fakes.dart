// Firebase-ийн оронд тестэд ашиглах санах ойн сервер. Бодит Rules-ийг дуурайж
// зөвхөн давхардал, төлвийн зөрүүг шалгана.

import 'dart:async';

import 'package:kargo/core/app_exception.dart';
import 'package:kargo/data/remote/auth_remote.dart';
import 'package:kargo/data/remote/package_remote.dart';
import 'package:kargo/data/remote/remote_errors.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/cargo_package.dart';
import 'package:kargo/models/package_details.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/models/status_entry.dart';
import 'package:kargo/models/user_role.dart';

const bat = AppUser(id: 'bat', name: 'Бат', phone: '99112233', role: UserRole.customer);
const dorj = AppUser(id: 'dorj', name: 'Дорж', phone: '88445566', role: UserRole.customer);
const admin = AppUser(id: 'admin', name: 'Админ', phone: '99000000', role: UserRole.admin);

class FakePackageRemote implements PackageRemote {
  final docs = <String, PackageDetails>{};
  DateTime now = DateTime(2026, 12, 26, 10);
  bool offline = false;
  final _changes = StreamController<void>.broadcast();

  void _connect() {
    if (offline) throw const OfflineException();
  }

  @override
  Future<List<PackageDetails>> fetchAll({String? ownerId}) async {
    _connect();
    return _ownedBy(ownerId);
  }

  List<PackageDetails> _ownedBy(String? ownerId) =>
      docs.values.where((d) => ownerId == null || d.package.ownerId == ownerId).toList();

  @override
  Stream<List<PackageDetails>> watchAll({String? ownerId}) =>
      _changes.stream.map((_) => _ownedBy(ownerId));

  @override
  Future<PackageDetails?> fetch(String trackCode) async {
    _connect();
    return docs[trackCode];
  }

  @override
  Future<void> create(AppUser owner,
      {required String trackCode, required String description}) async {
    _connect();
    if (docs.containsKey(trackCode)) throw const TrackCodeTakenException();
    docs[trackCode] = (
      package: CargoPackage(
        trackCode: trackCode,
        description: description,
        ownerId: owner.id,
        ownerName: owner.name,
        ownerPhone: owner.phone,
        status: PackageStatus.registered,
        createdAt: now,
      ),
      history: [StatusEntry(PackageStatus.registered, now)],
    );
    _changes.add(null);
  }

  @override
  Future<void> edit(AppUser owner, String oldTrackCode,
      {required String trackCode, required String description}) async {
    _connect();
    if (trackCode != oldTrackCode && docs.containsKey(trackCode)) {
      throw const TrackCodeTakenException();
    }
    docs.remove(oldTrackCode);
    await create(owner, trackCode: trackCode, description: description);
  }

  @override
  Future<void> delete(String trackCode) async {
    _connect();
    docs.remove(trackCode);
    _changes.add(null);
  }

  @override
  Future<void> setWeight(String trackCode, {required int weightGrams, required int price}) async {
    _connect();
    _update(trackCode, weightGrams: weightGrams, price: price);
  }

  @override
  Future<void> setStatus(String trackCode,
      {required PackageStatus from, required PackageStatus to}) async {
    _connect();
    if (docs[trackCode]!.package.status != from) throw const StaleStatusException();
    _update(trackCode, status: to);
  }

  void _update(String trackCode, {PackageStatus? status, int? weightGrams, int? price}) {
    final (:package, :history) = docs[trackCode]!;
    docs[trackCode] = (
      package: CargoPackage(
        trackCode: package.trackCode,
        description: package.description,
        ownerId: package.ownerId,
        ownerName: package.ownerName,
        ownerPhone: package.ownerPhone,
        createdAt: package.createdAt,
        status: status ?? package.status,
        weightGrams: weightGrams ?? package.weightGrams,
        price: price ?? package.price,
      ),
      history: [...history, if (status != null) StatusEntry(status, now)],
    );
    _changes.add(null);
  }
}

class FakeAuthRemote implements AuthRemote {
  /// [signedIn] нь аль хэдийн нэвтэрсэн хэрэглэгч (нууц үг нь хамаагүй).
  FakeAuthRemote([AppUser? signedIn]) : signedInId = signedIn?.id {
    if (signedIn != null) _accounts[signedIn.phone] = (signedIn, '');
  }

  final _accounts = <String, (AppUser, String)>{};
  String? signedInId;
  bool offline = false;

  @override
  Future<String?> currentId() async => signedInId;

  @override
  Future<AppUser?> profile(String id) async {
    if (offline) throw const OfflineException();
    return _accounts.values.map((a) => a.$1).where((u) => u.id == id).firstOrNull;
  }

  @override
  Future<AppUser> register(
      {required String name, required String phone, required String password}) async {
    if (_accounts.containsKey(phone)) throw const PhoneTakenException();
    final user = AppUser(id: 'uid-$phone', name: name, phone: phone, role: UserRole.customer);
    _accounts[phone] = (user, password);
    signedInId = user.id;
    return user;
  }

  @override
  Future<AppUser> login({required String phone, required String password}) async {
    final account = _accounts[phone];
    if (account?.$2 != password) throw const AppException('Утас эсвэл нууц үг буруу байна');
    signedInId = account!.$1.id;
    return account.$1;
  }

  @override
  Future<void> logout() async => signedInId = null;

  void deleteAccounts() => _accounts.clear();
}
