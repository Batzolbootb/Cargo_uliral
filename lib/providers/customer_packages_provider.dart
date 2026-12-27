import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/package_repository.dart';
import '../models/app_user.dart';
import '../models/cargo_package.dart';
import 'load_state.dart';

/// Хэрэглэгчийн өөрийн ачааны жагсаалт ба нэмэх, засах, устгах.
///
/// Router хэрэглэгчийн хэсэгт (ShellRoute) орох үед үүсч, гарахад устдаг тул
/// [_user] тогтмол — өөр хүн нэвтэрвэл шинэ provider үүснэ.
class CustomerPackagesProvider extends ChangeNotifier {
  CustomerPackagesProvider(this._repository, this._user);

  final PackageRepository _repository;
  final AppUser _user;

  LoadState<List<CargoPackage>> _state = const Loading();
  bool _isSaving = false;
  bool _disposed = false;

  LoadState<List<CargoPackage>> get state => _state;
  bool get isSaving => _isSaving;

  /// Өгөгдлөө дахин уншина. Өмнөх жагсаалт байвал шинэ нь иртэл харагдсаар байна.
  Future<void> load() async {
    if (_state is Failed) {
      _state = const Loading();
      _notify();
    }
    try {
      _state = Loaded(await _repository.myPackages(_user));
    } catch (e) {
      _state = Failed(messageOf(e));
    }
    _notify();
  }

  Future<CargoPackage> findForEdit(String trackCode) =>
      _repository.getForEdit(_user, trackCode);

  /// Амжилттай бол null, үгүй бол хэрэглэгчид харуулах алдааны мессеж.
  Future<String?> add(String trackCode, String description) =>
      _save(() => _repository.add(_user, trackCode: trackCode, description: description));

  Future<String?> edit(String oldTrackCode, String trackCode, String description) =>
      _save(() => _repository.edit(_user, oldTrackCode,
          trackCode: trackCode, description: description));

  Future<String?> delete(String trackCode) =>
      _save(() => _repository.delete(_user, trackCode));

  /// Хадгалж байх үед товч идэвхгүй (давхар дарагдахгүй). Амжилттай бол жагсаалтыг шинэчилнэ.
  Future<String?> _save(Future<void> Function() action) async {
    _isSaving = true;
    _notify();
    try {
      await action();
      await load();
      return null;
    } catch (e) {
      return messageOf(e);
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  /// Хүсэлт явж байх хооронд хэрэглэгч гарвал provider устсан байж болно.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
