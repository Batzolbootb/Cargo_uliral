// Эрхийн шалгалт — нэг газар. UI товчоо нуухад, repository үйлдлийг
// гүйцэтгэхийн өмнө ижил функцийг ашиглана.

import '../models/app_user.dart';
import '../models/cargo_package.dart';
import '../models/package_status.dart';

bool canViewPackage(AppUser user, CargoPackage package) =>
    user.isAdmin || package.ownerId == user.id;

bool canAddPackage(AppUser user) => !user.isAdmin;

/// Засах, устгах: зөвхөн эзэн нь, зөвхөн «Бүртгүүлсэн» төлөвт.
bool canModifyPackage(AppUser user, CargoPackage package) =>
    !user.isAdmin &&
    package.ownerId == user.id &&
    package.status == PackageStatus.registered;

/// Жин бүртгэх, төлөв солих, бүх ачааг харах.
bool canManagePackages(AppUser user) => user.isAdmin;
