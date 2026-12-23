import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Нэвтэрсэн хэрэглэгчийн id — апп хаагаад нээхэд нэвтэрсэн хэвээр байлгана.
/// Интерфейсээр салгасан тул тестэд [MemorySessionStorage] өгнө.
abstract interface class SessionStorage {
  Future<int?> read();
  Future<void> write(int userId);
  Future<void> clear();
}

/// Android-д Keystore-оор шифрлэж хадгална. Ил файлд байвал id-г админыхаар
/// сольж нэвтрэх боломжтой болно.
class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage();

  static const _key = 'user_id';
  static const _storage = FlutterSecureStorage();

  @override
  Future<int?> read() async => int.tryParse(await _storage.read(key: _key) ?? '');

  @override
  Future<void> write(int userId) => _storage.write(key: _key, value: '$userId');

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this._userId]);

  int? _userId;

  @override
  Future<int?> read() async => _userId;

  @override
  Future<void> write(int userId) async => _userId = userId;

  @override
  Future<void> clear() async => _userId = null;
}
