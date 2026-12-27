import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/cargo_package.dart';
import 'status_chip.dart';

/// Дэлгэрэнгүйн дээд карт: трак код, төлөв, тайлбар, жин, үнэ.
class PackageInfoCard extends StatelessWidget {
  const PackageInfoCard(this.package, {super.key, this.showOwner = false});

  final CargoPackage package;

  /// Админд эзний нэр, утас нэмж харуулна.
  final bool showOwner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Төлөв тусдаа мөрөнд: хажууд нь байвал урт код нарийн дэлгэцэд хуваагдана.
            Text(package.trackCode, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(package.description),
            const SizedBox(height: 8),
            StatusChip(package.status),
            const Divider(height: 24),
            if (showOwner) ...[
              _InfoRow('Эзэн', package.ownerName),
              _InfoRow('Утас', package.ownerPhone),
            ],
            _InfoRow(
              'Жин',
              switch (package.weightGrams) {
                final grams? => formatWeight(grams),
                null => 'Жинлээгүй',
              },
            ),
            _InfoRow(
              'Үнэ',
              switch (package.price) {
                final price? => formatMoney(price),
                null => 'Жинлэсний дараа бодогдоно',
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(label, style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
          ),
          Expanded(child: Text(value, style: theme.textTheme.titleSmall)),
        ],
      ),
    );
  }
}
