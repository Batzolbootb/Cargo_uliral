import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';

/// Нэвтэрсэн хэрэглэгч. Router үүнийг сонсож, нэвтрэх, гарах бүрт redirect-ээ
/// дахин шалгана.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);

  final AuthRepository _repository;

  AppUser? _user;
  bool _isLoading = false;

  AppUser? get user => _user;
  bool get isLoading => _isLoading;

  /// Апп нээгдэхэд (runApp-аас өмнө) нэг удаа дуудна.
  Future<void> restore() async {
    try {
      _user = await _repository.restore();
    } catch (e) {
      debugPrint('Session сэргээж чадсангүй: $e');
      _user = null;
    }
    notifyListeners();
  }

  /// Амжилттай бол null, үгүй бол хэрэглэгчид харуулах алдааны мессеж.
  Future<String?> login(String phone, String password) =>
      _run(() => _repository.login(phone: phone.trim(), password: password));

  Future<String?> register(String name, String phone, String password) => _run(
      () => _repository.register(name: name.trim(), phone: phone.trim(), password: password));

  Future<void> logout() async {
    await _repository.logout();
    _user = null;
    notifyListeners();
  }

  Future<String?> _run(Future<AppUser> Function() action) async {
    _isLoading = true;
    notifyListeners();
    try {
      _user = await action();
      return null;
    } catch (e) {
      return messageOf(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
