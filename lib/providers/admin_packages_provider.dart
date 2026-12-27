import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/package_repository.dart';
import '../models/app_user.dart';
import '../models/package_status.dart';
import 'load_state.dart';

/// Админы жагсаалт (хайлт, шүүлт, тоо) ба жин бүртгэх, төлөв солих.
class AdminPackagesProvider extends ChangeNotifier {
  AdminPackagesProvider(this._repository, this._user) {
    _changes = _repository.changes(_user).listen((_) => _show(), onError: _onWatchError);
  }

  static const _pageSize = 20;

  final PackageRepository _repository;
  final AppUser _user;

  LoadState<PackageOverview> _state = const Loading();
  String _query = '';
  PackageStatus? _status;
  bool _isSaving = false;
  bool _disposed = false;
  int _lastRequest = 0;
  int _limit = _pageSize;

  /// Серверийн өөрчлөлт: шинэ ачаа бүртгэгдэхэд жагсаалт, тоо өөрөө шинэчлэгдэнэ.
  late final StreamSubscription<void> _changes;

  LoadState<PackageOverview> get state => _state;

  /// Сонгосон шүүлт; null бол бүх төлөв.
  PackageStatus? get status => _status;
  bool get isFiltered => _query.isNotEmpty || _status != null;
  bool get isSaving => _isSaving;

  Future<void> search(String query) {
    _query = query.trim();
    _limit = _pageSize;
    return _show();
  }

  Future<void> filterBy(PackageStatus? status) {
    _status = status;
    _limit = _pageSize;
    return _show();
  }

  /// Дараагийн 20 ачааг нэмж харуулна.
  Future<void> loadMore() {
    _limit += _pageSize;
    return _show();
  }

  /// Серверээс шинэчилж уншина. Хайлт, шүүлт үүнийг дуудахгүй, SQLite-аас уншина.
  Future<void> load() => _show(refresh: true);

  /// Хурдан бичихэд хэд хэдэн хайлт зэрэг явна. Зөвхөн хамгийн сүүлийнхийг авна:
  /// оройтож ирсэн хуучин хариу шинэ үр дүнг дарж бичихгүй.
  Future<void> _show({bool refresh = false}) async {
    final request = ++_lastRequest;
    if (_state is Failed) _state = const Loading();
    _notify();
    LoadState<PackageOverview> result;
    try {
      if (refresh) await _repository.refreshAll(_user);
      result = Loaded(
          await _repository.overview(_user, query: _query, status: _status, limit: _limit));
    } catch (e) {
      result = Failed(messageOf(e));
    }
    if (request != _lastRequest) return;
    _state = result;
    _notify();
  }

  /// Амжилттай бол null, үгүй бол хэрэглэгчид харуулах алдааны мессеж.
  Future<String?> recordWeight(String trackCode, String weight) =>
      _save(() => _repository.recordWeight(_user, trackCode, weight));

  Future<String?> changeStatus(String trackCode, PackageStatus to) =>
      _save(() => _repository.changeStatus(_user, trackCode, to));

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

  /// Гарах үед сервер урсгалыг алдаагаар хаадаг. Жагсаалт хэвээр үлдэнэ.
  void _onWatchError(Object error) => debugPrint('Өөрчлөлт ажиглах зогслоо: $error');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _changes.cancel();
    super.dispose();
  }
}
