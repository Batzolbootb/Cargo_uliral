import '../models/app_user.dart';
import 'local/user_dao.dart';
import 'remote/auth_remote.dart';
import 'remote/remote_errors.dart';

/// Бүртгүүлэх, нэвтрэх, гарах, апп нээгдэхэд session сэргээх.
class AuthRepository {
  AuthRepository(this._remote, this._users);

  final AuthRemote _remote;
  final UserDao _users;

  /// Өмнө нэвтэрсэн хэрэглэгч. Интернэтгүй бол утсан дээрх хуулбараас. Хуулбар дахь
  /// ролийг өөрчилсөн ч серверийн өгөгдөлд хүрэхгүй: тэнд Security Rules шалгана.
  Future<AppUser?> restore() async {
    final id = await _remote.currentId();
    if (id == null) return null;
    try {
      final user = await _remote.profile(id);
      if (user == null) {
        await logout();
      } else {
        await _users.save(user);
      }
      return user;
    } on OfflineException {
      return _users.findById(id);
    }
  }

  /// Аппаас бүртгүүлсэн хүн үргэлж customer: роль сонгох параметр байхгүй.
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async =>
      _remember(await _remote.register(name: name, phone: phone, password: password));

  Future<AppUser> login({required String phone, required String password}) async =>
      _remember(await _remote.login(phone: phone, password: password));

  /// Хуулбарыг устгана: дараагийн хүн өмнөх хүний ачааг утсан дээрээс олохгүй.
  Future<void> logout() async {
    await _remote.logout();
    await _users.clear();
  }

  Future<AppUser> _remember(AppUser user) async {
    await _users.clear();
    await _users.save(user);
    return user;
  }
}
