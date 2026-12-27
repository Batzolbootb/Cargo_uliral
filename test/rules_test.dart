// Системийн дүрэм: үнэ, тариф, төлөвийн шилжилт, эрхийн шалгалт.

import 'package:flutter_test/flutter_test.dart';
import 'package:kargo/core/config.dart';
import 'package:kargo/core/permissions.dart';
import 'package:kargo/core/pricing.dart';
import 'package:kargo/core/status_rules.dart';
import 'package:kargo/models/app_user.dart';
import 'package:kargo/models/cargo_package.dart';
import 'package:kargo/models/package_status.dart';
import 'package:kargo/models/user_role.dart';

const bat = AppUser(id: 'bat', name: 'Бат', phone: '99112233', role: UserRole.customer);
const dorj = AppUser(id: 'dorj', name: 'Дорж', phone: '88112233', role: UserRole.customer);
const admin = AppUser(id: 'admin', name: 'Админ', phone: '99000000', role: UserRole.admin);

/// Батын ачаа.
CargoPackage package(PackageStatus status, {int? price}) => CargoPackage(
      trackCode: 'ABCD1234',
      description: 'Гутал',
      ownerId: bat.id,
      ownerName: bat.name,
      ownerPhone: bat.phone,
      status: status,
      price: price,
      createdAt: DateTime(2026, 12, 22),
    );

void main() {
  group('Үнэ', () {
    test('даалгаврын жишээ (тариф 2500₮)', () {
      expect(calculatePrice(2500, tariff: 2500), 6250);
      expect(calculatePrice(1234, tariff: 2500), 3085);
      expect(calculatePrice(500, tariff: 2500), 3000, reason: 'доод үнэ');
    });

    test('бүхэл төгрөгт дугуйлна, хагасыг дээш', () {
      expect(calculatePrice(2001, tariff: 2500), 5003, reason: '5002.5');
      expect(calculatePrice(2001, tariff: 2600), 5203, reason: '5202.6');
      expect(calculatePrice(2001, tariff: 2700), 5403, reason: '5402.7');
      expect(calculatePrice(2002, tariff: 2700), 5405, reason: '5405.4');
    });

    test('тариф оюутны кодын сүүлийн цифрээс бодогдоно', () {
      expect(tariffForCode('B123456780'), 2500);
      expect(tariffForCode('B123456787'), 3200);
      expect(calculatePrice(10000), 10 * tariffPerKg);
    });

    test('нийт төлбөрт олгосон ба жинлээгүй ачаа орохгүй', () {
      expect(unpaidTotal([]), 0);
      expect(
        unpaidTotal([
          package(PackageStatus.registered),
          package(PackageStatus.arrived, price: 3000),
          package(PackageStatus.inUb, price: 6250),
          package(PackageStatus.delivered, price: 9000),
        ]),
        9250,
      );
    });
  });

  group('Төлөвийн шилжилт', () {
    // Боломжит 25 хослолыг бүгдийг шалгана: зөвхөн дараалсан 4 нь зөв.
    test('зөвхөн нэг алхам урагш', () {
      final allowed = [
        for (final from in PackageStatus.values)
          for (final to in PackageStatus.values)
            if (transitionError(from: from, to: to, weightGrams: 1000) == null) (from, to),
      ];
      expect(allowed, [
        (PackageStatus.registered, PackageStatus.arrived),
        (PackageStatus.arrived, PackageStatus.shipping),
        (PackageStatus.shipping, PackageStatus.inUb),
        (PackageStatus.inUb, PackageStatus.delivered),
      ]);
    });

    test('жингүй ачааг «Тээвэрлэж байна» болгохгүй', () {
      expect(
        transitionError(
            from: PackageStatus.arrived, to: PackageStatus.shipping, weightGrams: null),
        'Эхлээд ачааны жинг бүртгэнэ үү',
      );
    });

    test('жинг зөвхөн «Агуулахад ирсэн» төлөвт бүртгэнэ', () {
      final allowed = PackageStatus.values.where((s) => weighingError(s) == null);
      expect(allowed, [PackageStatus.arrived]);
    });
  });

  group('Эрх', () {
    test('хэрэглэгч зөвхөн өөрийн ачааг, админ бүгдийг харна', () {
      final p = package(PackageStatus.registered);
      expect(canViewPackage(bat, p), isTrue);
      expect(canViewPackage(dorj, p), isFalse);
      expect(canViewPackage(admin, p), isTrue);
    });

    test('засах, устгах: зөвхөн эзэн нь, зөвхөн «Бүртгүүлсэн» төлөвт', () {
      final registered = package(PackageStatus.registered);
      expect(canModifyPackage(bat, registered), isTrue);
      expect(canModifyPackage(dorj, registered), isFalse);
      expect(canModifyPackage(admin, registered), isFalse);
      for (final status in PackageStatus.values.skip(1)) {
        expect(canModifyPackage(bat, package(status)), isFalse, reason: status.label);
      }
    });

    test('ачаа нэмэх нь хэрэглэгчийн, жин ба төлөв нь админы эрх', () {
      expect(canAddPackage(bat), isTrue);
      expect(canAddPackage(admin), isFalse);
      expect(canManagePackages(bat), isFalse);
      expect(canManagePackages(admin), isTrue);
    });
  });
}
