import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/package_repository.dart';
import '../models/app_user.dart';
import '../models/package_details.dart';
import 'load_state.dart';

/// Нэг ачааны дэлгэрэнгүй ба төлөвийн түүх. Дэлгэц бүрд шинээр үүснэ.
class PackageDetailProvider extends ChangeNotifier {
  PackageDetailProvider(this._repository, this._user, this.trackCode);

  final PackageRepository _repository;
  final AppUser _user;
  final String trackCode;

  LoadState<PackageDetails> _state = const Loading();
  bool _disposed = false;

  LoadState<PackageDetails> get state => _state;

  Future<void> load() async {
    if (_state is Failed) {
      _state = const Loading();
      _notify();
    }
    try {
      _state = Loaded(await _repository.details(_user, trackCode));
    } catch (e) {
      _state = Failed(messageOf(e));
    }
    _notify();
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
