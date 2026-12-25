import 'package:sqflite/sqflite.dart';

import '../../core/app_exception.dart';
import '../../models/cargo_package.dart';
import '../../models/package_status.dart';
import '../../models/status_entry.dart';

/// packages, status_history хүснэгт. Эрх, дүрмийг PackageRepository шалгана;
/// энд зөвхөн SQL. Утгыг үргэлж `?` параметрээр дамжуулна.
class PackageDao {
  PackageDao(this._db);

  final Database _db;

  /// Ачаа бүр эзнийхээ нэр, утастай (JOIN users).
  static const _select = '''
    SELECT p.*, u.name AS owner_name, u.phone AS owner_phone
    FROM packages p JOIN users u ON u.id = p.owner_id''';

  /// Шинэ нь эхэндээ.
  Future<List<CargoPackage>> byOwner(int ownerId) async {
    final rows = await _db.rawQuery(
      '$_select WHERE p.owner_id = ? ORDER BY p.created_at DESC, p.id DESC',
      [ownerId],
    );
    return rows.map(CargoPackage.fromMap).toList();
  }

  Future<CargoPackage?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE p.id = ?', [id]);
    return rows.isEmpty ? null : CargoPackage.fromMap(rows.first);
  }

  /// Төлөвийн түүх, цагийн дарааллаар.
  Future<List<StatusEntry>> historyOf(int packageId) async {
    final rows = await _db.query(
      'status_history',
      where: 'package_id = ?',
      whereArgs: [packageId],
      orderBy: 'changed_at, id',
    );
    return rows.map(StatusEntry.fromMap).toList();
  }

  /// Ачаа ба түүхийн эхний мөр («Бүртгүүлсэн»)-ийг НЭГ transaction-д бичнэ:
  /// аль нэг нь бүтэхгүй бол хоёул буцаагдана. Шинэ ачааны id-г буцаана.
  Future<int> insert({
    required int ownerId,
    required String trackCode,
    required String description,
    required DateTime at,
  }) =>
      _uniqueTrackCode(() => _db.transaction((txn) async {
            final id = await txn.insert('packages', {
              'track_code': trackCode,
              'description': description,
              'owner_id': ownerId,
              'status': PackageStatus.registered.name,
              'created_at': at.millisecondsSinceEpoch,
              'updated_at': at.millisecondsSinceEpoch,
            });
            await txn.insert('status_history', {
              'package_id': id,
              'status': PackageStatus.registered.name,
              'changed_at': at.millisecondsSinceEpoch,
            });
            return id;
          }));

  /// `AND status = ?`: дэлгэц нээлттэй байх зуур төлөв өөрчлөгдсөн бол ч
  /// «Бүртгүүлсэн»-ээс гарсан ачаа засагдахгүй.
  Future<void> updateInfo(
    int id, {
    required String trackCode,
    required String description,
    required DateTime at,
  }) =>
      _uniqueTrackCode(() async {
        final changed = await _db.update(
          'packages',
          {
            'track_code': trackCode,
            'description': description,
            'updated_at': at.millisecondsSinceEpoch,
          },
          where: 'id = ? AND status = ?',
          whereArgs: [id, PackageStatus.registered.name],
        );
        if (changed == 0) throw const StaleStatusException();
      });

  /// Түүх нь ON DELETE CASCADE-аар хамт устна.
  Future<void> delete(int id) async {
    final deleted = await _db.delete(
      'packages',
      where: 'id = ? AND status = ?',
      whereArgs: [id, PackageStatus.registered.name],
    );
    if (deleted == 0) throw const StaleStatusException();
  }

  /// track_code-ийн UNIQUE зөрчлийг хэрэглэгчид ойлгомжтой алдаа болгоно.
  Future<T> _uniqueTrackCode<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const TrackCodeTakenException();
      rethrow;
    }
  }
}

class TrackCodeTakenException extends AppException {
  const TrackCodeTakenException() : super('Энэ трак код бүртгэлтэй байна');
}

class StaleStatusException extends AppException {
  const StaleStatusException() : super('Ачааны төлөв өөрчлөгдсөн байна. Дахин нээж үзнэ үү');
}
