import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/app_exception.dart';
import '../../models/app_user.dart';
import '../../models/cargo_package.dart';
import '../../models/package_details.dart';
import '../../models/package_status.dart';
import '../../models/status_entry.dart';
import 'remote_errors.dart';

/// Серверийн ачаа. Интерфейсээр салгасан тул тестэд Firebase хэрэггүй.
abstract interface class PackageRemote {
  /// [ownerId] null бол бүх ачаа (зөвхөн админд зөвшөөрөгдөнө).
  Future<List<PackageDetails>> fetchAll({String? ownerId});

  /// [fetchAll]-ийн жагсаалт өөрчлөгдөх бүрт шинээр ирнэ.
  Stream<List<PackageDetails>> watchAll({String? ownerId});

  /// Байхгүй эсвэл харах эрхгүй бол null.
  Future<PackageDetails?> fetch(String trackCode);
  Future<void> create(AppUser owner, {required String trackCode, required String description});
  Future<void> edit(
    AppUser owner,
    String oldTrackCode, {
    required String trackCode,
    required String description,
  });
  Future<void> delete(String trackCode);
  Future<void> setWeight(String trackCode, {required int weightGrams, required int price});
  Future<void> setStatus(
    String trackCode, {
    required PackageStatus from,
    required PackageStatus to,
  });
}

/// packages/{трак код}: код нь баримтын id тул давхардах боломжгүй. Түүх нь баримтын
/// history талбарт байгаа тул төлөвтэйгөө үргэлж хамт бичигдэнэ.
///
/// Бичилт бүр transaction: интернэтгүй үед дараалалд үлдэхгүй, шууд алдаа өгнө.
class FirestorePackageRemote implements PackageRemote {
  FirestorePackageRemote(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _packages => _db.collection('packages');

  /// Интернэтгүй үед Firestore-ийн хоосон кэш биш, алдаа ирэх ёстой.
  static const _fromServer = GetOptions(source: Source.server);

  @override
  Future<List<PackageDetails>> fetchAll({String? ownerId}) => guardRemote(() async {
        final snapshot = await _query(ownerId).get(_fromServer);
        return _parseAll(snapshot);
      });

  /// Интернэт тасрахад Firestore өөрийн (хоосон) кэшээс хариу өгдөг тул түүнийг
  /// алгасна: үгүй бол SQLite хуулбар хоосорно. Холбогдоход өөрөө үргэлжилнэ.
  @override
  Stream<List<PackageDetails>> watchAll({String? ownerId}) => _query(ownerId)
      .snapshots()
      .where((snapshot) => !snapshot.metadata.isFromCache)
      .map(_parseAll);

  /// Security Rules шүүлтүүр биш: хэрэглэгчийн query өөрөө ownerId-аар хязгаарлана.
  Query<Map<String, dynamic>> _query(String? ownerId) =>
      ownerId == null ? _packages : _packages.where('ownerId', isEqualTo: ownerId);

  static List<PackageDetails> _parseAll(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      [for (final doc in snapshot.docs) _parse(doc.data())];

  @override
  Future<PackageDetails?> fetch(String trackCode) => guardRemote(() async {
        try {
          final data = (await _packages.doc(trackCode).get(_fromServer)).data();
          return data == null ? null : _parse(data);
        } on FirebaseException catch (e) {
          if (e.code == 'permission-denied') return null;
          rethrow;
        }
      });

  @override
  Future<void> create(
    AppUser owner, {
    required String trackCode,
    required String description,
  }) =>
      _write(
        (txn) async => txn.set(_packages.doc(trackCode), _newData(owner, trackCode, description)),
        // Ийм кодтой баримт байвал set нь засвар болж, Rules татгалзана.
        denied: const TrackCodeTakenException(),
      );

  /// Баримтын id-г солих боломжгүй: код өөрчлөгдвөл хуучныг устгаад шинээр
  /// бүртгэнэ (нэг transaction), «Бүртгүүлсэн» огноо шинэчлэгдэнэ.
  @override
  Future<void> edit(
    AppUser owner,
    String oldTrackCode, {
    required String trackCode,
    required String description,
  }) =>
      _write(
        (txn) async {
          final old = await _requireStatus(txn, oldTrackCode, PackageStatus.registered);
          if (trackCode == oldTrackCode) {
            txn.update(old, {
              'description': description,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } else {
            txn.delete(old);
            txn.set(_packages.doc(trackCode), _newData(owner, trackCode, description));
          }
        },
        denied: trackCode == oldTrackCode
            ? const StaleStatusException()
            : const TrackCodeTakenException(),
      );

  @override
  Future<void> delete(String trackCode) => _write((txn) async =>
      txn.delete(await _requireStatus(txn, trackCode, PackageStatus.registered)));

  @override
  Future<void> setWeight(String trackCode, {required int weightGrams, required int price}) =>
      _write((txn) async {
        txn.update(await _requireStatus(txn, trackCode, PackageStatus.arrived), {
          'weightGrams': weightGrams,
          'price': price,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  @override
  Future<void> setStatus(
    String trackCode, {
    required PackageStatus from,
    required PackageStatus to,
  }) =>
      _write((txn) async {
        txn.update(await _requireStatus(txn, trackCode, from), {
          'status': to.name,
          'history.${to.name}': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

  Future<void> _write(
    Future<void> Function(Transaction txn) action, {
    AppException denied = const StaleStatusException(),
  }) =>
      guardRemote(
        () => _db.runTransaction(action),
        onCode: (code) => code == 'permission-denied' ? denied : null,
      );

  /// Дэлгэц нээлттэй байх зуур өөр хүн төлвийг сольсон бол бичихгүй.
  Future<DocumentReference<Map<String, dynamic>>> _requireStatus(
    Transaction txn,
    String trackCode,
    PackageStatus status,
  ) async {
    final ref = _packages.doc(trackCode);
    final data = (await txn.get(ref)).data();
    if (data?['status'] != status.name) throw const StaleStatusException();
    return ref;
  }

  static Map<String, Object?> _newData(AppUser owner, String trackCode, String description) => {
        'trackCode': trackCode,
        'description': description,
        'ownerId': owner.id,
        'ownerName': owner.name,
        'ownerPhone': owner.phone,
        'status': PackageStatus.registered.name,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'history': {PackageStatus.registered.name: FieldValue.serverTimestamp()},
      };

  static PackageDetails _parse(Map<String, dynamic> data) {
    final history = data['history'] as Map<String, dynamic>;
    return (
      package: CargoPackage(
        trackCode: data['trackCode'] as String,
        description: data['description'] as String,
        ownerId: data['ownerId'] as String,
        ownerName: data['ownerName'] as String,
        ownerPhone: data['ownerPhone'] as String,
        status: PackageStatus.values.byName(data['status'] as String),
        weightGrams: data['weightGrams'] as int?,
        price: data['price'] as int?,
        createdAt: (data['createdAt'] as Timestamp).toDate(),
      ),
      history: [
        for (final status in PackageStatus.values)
          if (history[status.name] case final Timestamp at) StatusEntry(status, at.toDate()),
      ],
    );
  }
}

class TrackCodeTakenException extends AppException {
  const TrackCodeTakenException() : super('Энэ трак код бүртгэлтэй байна');
}

class StaleStatusException extends AppException {
  const StaleStatusException() : super('Ачааны төлөв өөрчлөгдсөн байна. Дахин нээж үзнэ үү');
}
