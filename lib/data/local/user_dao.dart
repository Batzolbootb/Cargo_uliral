import 'package:sqflite/sqflite.dart';

import '../../core/app_exception.dart';
import '../../models/app_user.dart';
import '../../models/user_role.dart';

/// users хүснэгт. Утгыг SQL мөрөнд залгахгүй, үргэлж `?` параметрээр дамжуулна.
class UserDao {
  UserDao(this._db);

  final Database _db;

  Future<AppUser?> findById(int id) async {
    final rows = await _db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  /// Нэвтрэхэд хэрэгтэй хэрэглэгч ба hash. Утас бүртгэлгүй бол null.
  Future<(AppUser, String)?> findWithHash(String phone) async {
    final rows = await _db.query('users', where: 'phone = ?', whereArgs: [phone], limit: 1);
    if (rows.isEmpty) return null;
    return (AppUser.fromMap(rows.first), rows.first['password_hash']! as String);
  }

  /// Утас давхардвал [PhoneTakenException]. Шалгалтыг phone-ийн UNIQUE хийнэ:
  /// урьдчилж SELECT хийвэл хоёр бүртгэл зэрэг орох үед давхардал гарч болно.
  Future<AppUser> insert({
    required String name,
    required String phone,
    required String passwordHash,
    required UserRole role,
  }) async {
    try {
      final id = await _db.insert('users', {
        'name': name,
        'phone': phone,
        'password_hash': passwordHash,
        'role': role.name,
      });
      return AppUser(id: id, name: name, phone: phone, role: role);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) throw const PhoneTakenException();
      rethrow;
    }
  }
}

class PhoneTakenException extends AppException {
  const PhoneTakenException() : super('Энэ утсаар бүртгэл үүссэн байна');
}
