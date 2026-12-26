import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/package_repository.dart';
import '../models/app_user.dart';
import '../models/package_status.dart';
import 'load_state.dart';

/// Админы жагсаалт (хайлт, шүүлт, тоо) ба жин бүртгэх, төлөв солих.
class AdminPackagesProvider extends ChangeNotifier {
  AdminPackagesProvider(this._repository, this._user);

  final PackageRepository _repository;
  final AppUser _user;

  LoadState<PackageOverview> _state = const Loading();
  String _query = '';
  PackageStatus? _status;
  bool _isSaving = false;
  bool _disposed = false;
  int _lastRequest = 0;

  LoadState<PackageOverview> get state => _state;

  /// Сонгосон шүүлт; null бол бүх төлөв.
  PackageStatus? get status => _status;
  bool get isFiltered => _query.isNotEmpty || _status != null;
  bool get isSaving => _isSaving;

  Future<void> search(String query) {
    _query = query.trim();
    return load();
  }

  Future<void> filterBy(PackageStatus? status) {
    _status = status;
    return load();
  }

  /// Хурдан бичихэд хэд хэдэн хайлт зэрэг явна. Зөвхөн хамгийн сүүлийнхийг авна:
  /// оройтож ирсэн хуучин хариу шинэ үр дүнг дарж бичихгүй.
  Future<void> load() async {
    final request = ++_lastRequest;
    if (_state is Failed) _state = const Loading();
    _notify();
    LoadState<PackageOverview> result;
    try {
      result = Loaded(await _repository.overview(_user, query: _query, status: _status));
    } catch (e) {
      result = Failed(messageOf(e));
    }
    if (request != _lastRequest) return;
    _state = result;
    _notify();
  }

  /// Амжилттай бол null, үгүй бол хэрэглэгчид харуулах алдааны мессеж.
  Future<String?> recordWeight(int id, String weight) =>
      _save(() => _repository.recordWeight(_user, id, weight));

  Future<String?> changeStatus(int id, PackageStatus to) =>
      _save(() => _repository.changeStatus(_user, id, to));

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

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
