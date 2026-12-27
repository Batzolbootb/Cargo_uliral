import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/app_exception.dart';
import '../../core/config.dart';
import '../../models/app_user.dart';
import '../../models/user_role.dart';
import 'remote_errors.dart';

/// Серверийн бүртгэл, нэвтрэлт. Интерфейсээр салгасан тул тестэд Firebase хэрэггүй.
abstract interface class AuthRemote {
  /// Энэ төхөөрөмжид нэвтэрсэн хэрэглэгчийн id. Firebase өөрөө хадгалдаг.
  Future<String?> currentId();
  Future<AppUser?> profile(String id);
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  });
  Future<AppUser> login({required String phone, required String password});
  Future<void> logout();
}

/// Нууц үгийг Firebase Authentication хадгална (hash-аар, аппад хэзээ ч буцаж
/// ирэхгүй). Нэр, утас, роль нь Firestore-ийн users/{uid}-д.
class FirebaseAuthRemote implements AuthRemote {
  FirebaseAuthRemote(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String id) => _db.collection('users').doc(id);

  @override
  Future<String?> currentId() async => (await _auth.authStateChanges().first)?.uid;

  @override
  Future<AppUser?> profile(String id) => guardRemote(() async {
        final data = (await _doc(id).get(const GetOptions(source: Source.server))).data();
        return data == null ? null : AppUser.fromMap({...data, 'id': id});
      });

  /// Роль үргэлж customer; өөр утга бичвэл Security Rules татгалзана.
  @override
  Future<AppUser> register({
    required String name,
    required String phone,
    required String password,
  }) async {
    final credential = await guardRemote(
      () => _auth.createUserWithEmailAndPassword(email: loginEmail(phone), password: password),
      onCode: (code) => code == 'email-already-in-use' ? const PhoneTakenException() : null,
    );
    final account = credential.user!;
    final user = AppUser(id: account.uid, name: name, phone: phone, role: UserRole.customer);
    try {
      await guardRemote(() => _doc(user.id).set({
            'name': user.name,
            'phone': user.phone,
            'role': user.role.name,
          }));
    } catch (_) {
      // Профайлгүй бүртгэл үлдвэл энэ утсаар дахин бүртгүүлж чадахгүй болно.
      await account.delete();
      rethrow;
    }
    return user;
  }

  /// Утас бүртгэлгүй, нууц үг буруу хоёрт ижил мессеж: аль утас бүртгэлтэйг задруулахгүй.
  @override
  Future<AppUser> login({required String phone, required String password}) async {
    final credential = await guardRemote(
      () => _auth.signInWithEmailAndPassword(email: loginEmail(phone), password: password),
      onCode: (code) => switch (code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          const AppException('Утас эсвэл нууц үг буруу байна'),
        'too-many-requests' =>
          const AppException('Хэт олон удаа оролдлоо. Түр хүлээгээд дахин оролдоно уу'),
        _ => null,
      },
    );
    try {
      final user = await profile(credential.user!.uid);
      if (user == null) throw const AppException('Хэрэглэгчийн мэдээлэл олдсонгүй');
      return user;
    } catch (_) {
      // Дэлгэц нэвтрээгүй гэж харуулж байхад Firebase нэвтэрсэн үлдэх ёсгүй.
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<void> logout() => _auth.signOut();
}

class PhoneTakenException extends AppException {
  const PhoneTakenException() : super('Энэ утсаар бүртгэл үүссэн байна');
}
