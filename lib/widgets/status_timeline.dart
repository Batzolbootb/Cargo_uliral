import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/package_status.dart';
import '../models/status_entry.dart';

/// Таван төлөвийг дарааллаар нь: орсон бол огноотой, ороогүй бол саарал.
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key, required this.history});

  final List<StatusEntry> history;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reachedAt = {for (final entry in history) entry.status: entry.changedAt};
    return Column(
      children: [
        for (final status in PackageStatus.values)
          if (reachedAt[status] case final at?)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.check_circle, color: scheme.primary),
              title: Text(status.label),
              trailing: Text(formatDateTime(at)),
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.radio_button_unchecked, color: scheme.outline),
              title: Text(status.label, style: TextStyle(color: scheme.outline)),
              trailing: Text('—', style: TextStyle(color: scheme.outline)),
            ),
      ],
    );
  }
}
