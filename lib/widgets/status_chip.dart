import 'package:flutter/material.dart';

import '../models/package_status.dart';

/// Төлөв бүрийн дүрс. UI-д л хэрэгтэй тул моделд биш энд.
extension PackageStatusIcon on PackageStatus {
  IconData get icon => switch (this) {
        PackageStatus.registered => Icons.edit_note,
        PackageStatus.arrived => Icons.warehouse_outlined,
        PackageStatus.shipping => Icons.local_shipping_outlined,
        PackageStatus.inUb => Icons.location_city_outlined,
        PackageStatus.delivered => Icons.check_circle_outline,
      };
}

/// Төлөвийг өнгө, дүрстэй харуулна.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final PackageStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      PackageStatus.registered => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      PackageStatus.arrived => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      PackageStatus.shipping => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
      PackageStatus.inUb => (scheme.primaryContainer, scheme.onPrimaryContainer),
      PackageStatus.delivered => (scheme.primary, scheme.onPrimary),
    };
    return Chip(
      avatar: Icon(status.icon, size: 16, color: foreground),
      label: Text(status.label, style: TextStyle(color: foreground)),
      backgroundColor: background,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
