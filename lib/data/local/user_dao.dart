import 'package:sqflite/sqflite.dart';

import '../../models/app_user.dart';

/// users хүснэгт. Утгыг SQL мөрөнд залгахгүй, үргэлж `?` параметрээр дамжуулна.
class UserDao {
  UserDao(this._db);

  final Database _db;

  Future<AppUser?> findById(String id) async {
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<void> save(AppUser user) => saveUser(_db, user);

  /// Гарахад бүгдийг устгана: ачаа, түүх нь ON DELETE CASCADE-аар хамт устна.
  Future<void> clear() => _db.delete('users');
}

/// Байвал шинэчилнэ, үгүй бол нэмнэ. ConflictAlgorithm.replace нь мөрийг устгаад
/// нэмдэг тул эзний ачаанууд CASCADE-аар алга болно — тиймээс ашиглахгүй.
Future<void> saveUser(DatabaseExecutor db, AppUser user) async {
  final values = {'name': user.name, 'phone': user.phone, 'role': user.role.name};
  final updated = await db.update('users', values, where: 'id = ?', whereArgs: [user.id]);
  if (updated == 0) await db.insert('users', {'id': user.id, ...values});
}
