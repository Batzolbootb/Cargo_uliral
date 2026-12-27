import 'user_role.dart';

/// Бүртгэлтэй хэрэглэгч. Нууц үг байхгүй: түүнийг зөвхөн Firebase Auth мэднэ.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
  });

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id']! as String,
        name: map['name']! as String,
        phone: map['phone']! as String,
        role: UserRole.values.byName(map['role']! as String),
      );

  /// Firebase Auth-ийн uid.
  final String id;
  final String name;
  final String phone;
  final UserRole role;

  bool get isAdmin => role == UserRole.admin;
}
