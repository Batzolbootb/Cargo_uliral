import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/app_exception.dart';
import '../data/package_repository.dart';
import '../models/app_user.dart';
import '../models/package_details.dart';
import 'load_state.dart';

/// Нэг ачааны дэлгэрэнгүй ба төлөвийн түүх. Дэлгэц бүрд шинээр үүснэ.
class PackageDetailProvider extends ChangeNotifier {
  PackageDetailProvider(this._repository, this._user, this.trackCode) {
    _changes = _repository.changes(_user).listen((_) => _show(), onError: _onWatchError);
  }

  final PackageRepository _repository;
  final AppUser _user;
  final String trackCode;

  LoadState<PackageDetails> _state = const Loading();
  bool _disposed = false;

  /// Серверийн өөрчлөлт: админ жинлэх, төлөв солиход дэлгэц өөрөө шинэчлэгдэнэ.
  late final StreamSubscription<void> _changes;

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

  /// Ачаа хуулбарт байхгүй (дөнгөж устгасан, кодыг нь зассан) бол дэлгэцийг
  /// хөндөхгүй: удахгүй хаагдах дэлгэц дээр алдаа анивчихаас сэргийлнэ.
  Future<void> _show() async {
    try {
      final details = await _repository.cachedDetails(_user, trackCode);
      if (details == null) return;
      _state = Loaded(details);
      _notify();
    } catch (e) {
      debugPrint('Дэлгэрэнгүй шинэчилж чадсангүй: $e');
    }
  }

  /// Гарах үед сервер урсгалыг алдаагаар хаадаг. Дэлгэц хэвээр үлдэнэ.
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
