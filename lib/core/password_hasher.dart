import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show compute;

/// Нууц үгийг PBKDF2-HMAC-SHA256-аар hash хийнэ.
///
/// Хадгалах хэлбэр: `pbkdf2$<давталт>$<salt>$<hash>` (base64).
/// - salt: хэрэглэгч бүрд санамсаргүй тул ижил нууц үг өөр hash өгнө.
/// - олон давталт: нууц үгийг таах оролдлогыг удаашруулна.
class PasswordHasher {
  const PasswordHasher({this.iterations = 20000, this.background = true});

  final int iterations;

  /// true бол тусдаа isolate-д бодно — UI гацахгүй. Widget тестэд false.
  /// Хөтөч дээр isolate байхгүй тул compute үндсэн thread дээр ажиллуулна.
  final bool background;

  Future<String> hash(String password) async {
    final random = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));
    final key = await _derive(password, salt, iterations);
    return ['pbkdf2', iterations, base64Encode(salt), base64Encode(key)].join(r'$');
  }

  Future<bool> verify(String password, String stored) async {
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2') return false;
    final key = await _derive(password, base64Decode(parts[2]), int.parse(parts[1]));
    return _constantTimeEquals(key, base64Decode(parts[3]));
  }

  Future<Uint8List> _derive(String password, Uint8List salt, int rounds) async =>
      background
          ? compute(_pbkdf2, (password, salt, rounds))
          : _pbkdf2((password, salt, rounds));
}

/// PBKDF2-ийн эхний блок (32 байт) — SHA-256-ийн урттай тэнцүү тул хангалттай.
/// compute нэг л аргумент дамжуулдаг тул record авна.
Uint8List _pbkdf2((String, Uint8List, int) args) {
  final (password, salt, rounds) = args;
  final hmac = Hmac(sha256, utf8.encode(password));
  var block = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final result = Uint8List.fromList(block);
  for (var i = 1; i < rounds; i++) {
    block = hmac.convert(block).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= block[j];
    }
  }
  return result;
}

/// Эхний зөрүү дээр зогсдоггүй тул хугацаагаар нь hash-ийг таах боломжгүй.
bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
