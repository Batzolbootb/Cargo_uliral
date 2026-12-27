import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../core/app_exception.dart';

/// Сервер рүү хүрч чадсангүй. Унших үед repository үүнийг бариад SQLite-аас харуулна.
class OfflineException extends AppException {
  const OfflineException() : super('Интернэт холболтоо шалгаад дахин оролдоно уу');
}

const _offlineCodes = {'unavailable', 'deadline-exceeded', 'network-request-failed'};

/// Firebase-ийн дуудлага бүр үүгээр дамжина: сүлжээний алдаа, хэт удаан хариуг
/// [OfflineException] болгоно. Бусад кодыг [onCode] орчуулна, null бол алдаа хэвээр.
Future<T> guardRemote<T>(
  Future<T> Function() action, {
  AppException? Function(String code)? onCode,
}) async {
  try {
    return await action().timeout(const Duration(seconds: 15));
  } on TimeoutException {
    throw const OfflineException();
  } on FirebaseException catch (e) {
    if (_offlineCodes.contains(e.code)) throw const OfflineException();
    final translated = onCode?.call(e.code);
    if (translated != null) throw translated;
    rethrow;
  }
}
