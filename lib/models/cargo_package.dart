import 'package_status.dart';

/// Нэг ачаа (эзний нэр, утастай хамт — packages JOIN users).
class CargoPackage {
  const CargoPackage({
    required this.trackCode,
    required this.description,
    required this.ownerId,
    required this.ownerName,
    required this.ownerPhone,
    required this.status,
    required this.createdAt,
    this.weightGrams,
    this.price,
  });

  factory CargoPackage.fromMap(Map<String, Object?> map) => CargoPackage(
        trackCode: map['track_code']! as String,
        description: map['description']! as String,
        ownerId: map['owner_id']! as String,
        ownerName: map['owner_name']! as String,
        ownerPhone: map['owner_phone']! as String,
        status: PackageStatus.values.byName(map['status']! as String),
        weightGrams: map['weight_grams'] as int?,
        price: map['price'] as int?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      );

  /// Системд давхардахгүй тул ачааны id болно.
  final String trackCode;
  final String description;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final PackageStatus status;
  final DateTime createdAt;

  /// Админ жинлэх хүртэл null.
  final int? weightGrams;
  final int? price;
}

/// Олгогдоогүй ачаануудын нийт төлбөр. Жинлээгүй ачаа (price == null) 0 гэж тооцогдоно.
int unpaidTotal(Iterable<CargoPackage> packages) => packages
    .where((p) => p.status != PackageStatus.delivered)
    .fold(0, (sum, p) => sum + (p.price ?? 0));
