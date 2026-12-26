import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/cargo_package.dart';
import 'status_chip.dart';

/// Жагсаалтын нэг мөр: трак код, тайлбар, төлөв, үнэ.
class PackageCard extends StatelessWidget {
  const PackageCard({
    super.key,
    required this.package,
    required this.onTap,
    this.showOwner = false,
  });

  final CargoPackage package;
  final VoidCallback onTap;

  /// Админы жагсаалтад эзний нэр, утас нэмж харуулна.
  final bool showOwner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final price = package.price;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(package.trackCode, style: theme.textTheme.titleMedium)),
                  Text(
                    price == null ? 'Жинлээгүй' : formatMoney(price),
                    style: price == null
                        ? theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)
                        : theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                package.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (showOwner) ...[
                const SizedBox(height: 2),
                Text(
                  '${package.ownerName} · ${package.ownerPhone}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 8),
              StatusChip(package.status),
            ],
          ),
        ),
      ),
    );
  }
}
