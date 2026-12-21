// Төлөвийн дүрэм. Зөвшөөрөгдөх бол null, үгүй бол шалтгаан (validator-той ижил).

import '../models/package_status.dart';

/// Зөвхөн яг дараагийн шат руу. Жингүй ачаа «Тээвэрлэж байна» болохгүй.
String? transitionError({
  required PackageStatus from,
  required PackageStatus to,
  required int? weightGrams,
}) {
  if (from.next == null) return 'Ачааг аль хэдийн олгосон байна';
  if (to != from.next) return 'Төлөвийг зөвхөн нэг алхам урагшлуулна';
  if (to == PackageStatus.shipping && weightGrams == null) {
    return 'Эхлээд ачааны жинг бүртгэнэ үү';
  }
  return null;
}

/// Жинг зөвхөн «Агуулахад ирсэн» төлөвт бүртгэнэ.
String? weighingError(PackageStatus status) => status == PackageStatus.arrived
    ? null
    : 'Жинг зөвхөн «${PackageStatus.arrived.label}» төлөвт бүртгэнэ';
