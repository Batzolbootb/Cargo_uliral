import 'package:sqflite/sqflite.dart';

import '../../models/app_user.dart';
import '../../models/cargo_package.dart';
import '../../models/package_details.dart';
import '../../models/package_status.dart';
import '../../models/status_entry.dart';
import '../../models/user_role.dart';
import 'user_dao.dart';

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
  Future<List<CargoPackage>> byOwner(String ownerId) async {
    final rows = await _db.rawQuery(
      '$_select WHERE p.owner_id = ? ORDER BY p.created_at DESC, p.track_code',
      [ownerId],
    );
    return rows.map(CargoPackage.fromMap).toList();
  }

  /// Бүх ачаа (админ). [query] нь трак код эсвэл эзний утасны аль нэг хэсэг,
  /// [status] null бол бүх төлөв. instr() нь LIKE-аас ялгаатай нь `%`, `_`-г
  /// тусгай тэмдэгт гэж үздэггүй. [limit] нь хамгийн олондоо хэдэн мөр авахыг заана.
  Future<List<CargoPackage>> search({
    String query = '',
    PackageStatus? status,
    int? limit,
  }) async {
    final conditions = [
      if (query.isNotEmpty) '(instr(p.track_code, ?) > 0 OR instr(u.phone, ?) > 0)',
      if (status != null) 'p.status = ?',
    ];
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final rows = await _db.rawQuery(
      '$_select $where ORDER BY p.created_at DESC, p.track_code'
      '${limit == null ? '' : ' LIMIT ?'}',
      [
        if (query.isNotEmpty) ...[query, query],
        if (status != null) status.name,
        ?limit,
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

  Future<PackageDetails?> find(String trackCode) async {
    final rows = await _db.rawQuery('$_select WHERE p.track_code = ?', [trackCode]);
    if (rows.isEmpty) return null;
    final history = await _db.query(
      'status_history',
      where: 'track_code = ?',
      whereArgs: [trackCode],
      orderBy: 'changed_at',
    );
    return (
      package: CargoPackage.fromMap(rows.first),
      history: history.map(StatusEntry.fromMap).toList(),
    );
  }

  /// Хуулбарыг серверийн жагсаалтаар бүтэн солино: серверээс устсан ачаа эндээс ч
  /// устна. НЭГ transaction тул дундаас нь тасарвал өмнөх хуулбар хэвээр үлдэнэ.
  Future<void> replaceAll(List<PackageDetails> all) => _db.transaction((txn) async {
        await txn.delete('packages');
        for (final details in all) {
          await _insert(txn, details);
        }
      });

  Future<void> save(PackageDetails details) => _db.transaction((txn) async {
        await _delete(txn, details.package.trackCode);
        await _insert(txn, details);
      });

  /// Түүх нь ON DELETE CASCADE-аар хамт устна.
  Future<void> remove(String trackCode) => _delete(_db, trackCode);

  static Future<void> _delete(DatabaseExecutor db, String trackCode) =>
      db.delete('packages', where: 'track_code = ?', whereArgs: [trackCode]);

  /// Эзэн, ачаа, түүх гурвыг дуудсан transaction-д нь бичнэ.
  static Future<void> _insert(Transaction txn, PackageDetails details) async {
    final package = details.package;
    await saveUser(
      txn,
      AppUser(
        id: package.ownerId,
        name: package.ownerName,
        phone: package.ownerPhone,
        role: UserRole.customer,
      ),
    );
    await txn.insert('packages', {
      'track_code': package.trackCode,
      'description': package.description,
      'owner_id': package.ownerId,
      'status': package.status.name,
      'weight_grams': package.weightGrams,
      'price': package.price,
      'created_at': package.createdAt.millisecondsSinceEpoch,
    });
    for (final entry in details.history) {
      await txn.insert('status_history', {
        'track_code': package.trackCode,
        'status': entry.status.name,
        'changed_at': entry.changedAt.millisecondsSinceEpoch,
      });
    }
  }
}
