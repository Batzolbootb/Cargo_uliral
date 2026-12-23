import '../core/app_exception.dart';
import '../core/password_hasher.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
import 'local/session_storage.dart';
import 'local/user_dao.dart';

/// Бүртгүүлэх, нэвтрэх, гарах, апп нээгдэхэд session сэргээх.
class AuthRepository {
  /// Тестэд [hasher]-т цөөн давталттай PasswordHasher өгч хурдасгана.
  AuthRepository(this._users, this._session, {PasswordHasher? hasher})
      : _hasher = hasher ?? const PasswordHasher();

  final UserDao _users;
  final SessionStorage _session;
  final PasswordHasher _hasher;

  /// Өмнө нэвтэрсэн хэрэглэгч. Хадгалсан id-тай хэрэглэгч санд байхгүй бол
  /// (жишээ нь өгөгдөл устсан) session-ийг цэвэрлэнэ.
  Future<AppUser?> restore() async {
    final id = await _session.read();
    if (id == null) return null;
    final user = await _users.findById(id);
    if (user == null) await _session.clear();
    return user;
  }

  /// Аппаас бүртгүүлсэн хүн үргэлж customer: роль сонгох параметр байхгүй.
  /// Нууц үгийг биш, зөвхөн hash-ийг нь хадгална.
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final user = await _users.insert(
      name: name,
      phone: phone,
      passwordHash: await _hasher.hash(password),
      role: UserRole.customer,
    );
    await _session.write(user.id);
    return user;
  }

  /// Утас бүртгэлгүй, нууц үг буруу хоёрт ижил мессеж: аль утас бүртгэлтэйг задруулахгүй.
  Future<AppUser> login({required String phone, required String password}) async {
    final found = await _users.findWithHash(phone);
    if (found == null || !await _hasher.verify(password, found.$2)) {
      throw const AppException('Утас эсвэл нууц үг буруу байна');
    }
    await _session.write(found.$1.id);
    return found.$1;
  }

  Future<void> logout() => _session.clear();
}
