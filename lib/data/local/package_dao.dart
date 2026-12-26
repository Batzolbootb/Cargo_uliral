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

  /// Бүх ачаа (админ). [query] нь трак код эсвэл эзний утасны аль нэг хэсэг,
  /// [status] null бол бүх төлөв. instr() нь LIKE-аас ялгаатай нь `%`, `_`-г
  /// тусгай тэмдэгт гэж үздэггүй.
  Future<List<CargoPackage>> search({String query = '', PackageStatus? status}) async {
    final conditions = [
      if (query.isNotEmpty) '(instr(p.track_code, ?) > 0 OR instr(u.phone, ?) > 0)',
      if (status != null) 'p.status = ?',
    ];
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await _db.rawQuery(
      '$_select $where ORDER BY p.created_at DESC, p.id DESC',
      [
        if (query.isNotEmpty) ...[query, query],
        if (status != null) status.name,
      ],
    );
    return rows.map(CargoPackage.fromMap).toList();
  }

  /// Төлөв тус бүрийн ачааны тоо. GROUP BY хоосон төлвийг буцаадаггүй тул 0-ээр нөхнө.
  Future<Map<PackageStatus, int>> countByStatus() async {
    final rows =
        await _db.rawQuery('SELECT status, COUNT(*) AS total FROM packages GROUP BY status');
    final totals = {for (final row in rows) row['status']: row['total']! as int};
    return {for (final status in PackageStatus.values) status: totals[status.name] ?? 0};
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

  /// Жин ба үнийг хамт бичнэ. Зөвхөн «Агуулахад ирсэн» төлөвт.
  Future<void> updateWeight(
    int id, {
    required int weightGrams,
    required int price,
    required DateTime at,
  }) async {
    final changed = await _db.update(
      'packages',
      {
        'weight_grams': weightGrams,
        'price': price,
        'updated_at': at.millisecondsSinceEpoch,
      },
      where: 'id = ? AND status = ?',
      whereArgs: [id, PackageStatus.arrived.name],
    );
    if (changed == 0) throw const StaleStatusException();
  }

  /// Шинэ төлөв ба түүхийн мөрийг НЭГ transaction-д бичнэ: төлөв солигдсон мөртөө
  /// түүхгүй үлдэх боломжгүй. `AND status = ?` нь [from] хэвээр эсэхийг шалгана.
  Future<void> updateStatus(
    int id, {
    required PackageStatus from,
    required PackageStatus to,
    required DateTime at,
  }) =>
      _db.transaction((txn) async {
        final changed = await txn.update(
          'packages',
          {'status': to.name, 'updated_at': at.millisecondsSinceEpoch},
          where: 'id = ? AND status = ?',
          whereArgs: [id, from.name],
        );
        if (changed == 0) throw const StaleStatusException();
        await txn.insert('status_history', {
          'package_id': id,
          'status': to.name,
          'changed_at': at.millisecondsSinceEpoch,
        });
      });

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
