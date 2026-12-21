import 'user_role.dart';

/// Бүртгэлтэй хэрэглэгч. Нууц үгийн hash-ийг зориуд оруулаагүй — тэр нь
/// өгөгдлийн давхаргаас гарах шаардлагагүй.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    this.cloudUid,
  });

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id']! as int,
        name: map['name']! as String,
        phone: map['phone']! as String,
        role: UserRole.values.byName(map['role']! as String),
        cloudUid: map['cloud_uid'] as String?,
      );

  final int id;
  final String name;
  final String phone;
  final UserRole role;

  /// Firebase Authentication-ийн uid. Firebase тохируулаагүй бол null.
  final String? cloudUid;

  bool get isAdmin => role == UserRole.admin;
}
