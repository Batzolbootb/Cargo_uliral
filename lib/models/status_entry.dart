import 'package_status.dart';

/// Төлөвийн түүхийн нэг мөр: аль төлөвт хэзээ орсон.
class StatusEntry {
  const StatusEntry(this.status, this.changedAt);

  factory StatusEntry.fromMap(Map<String, Object?> map) => StatusEntry(
        PackageStatus.values.byName(map['status']! as String),
        DateTime.fromMillisecondsSinceEpoch(map['changed_at']! as int),
      );

  final PackageStatus status;
  final DateTime changedAt;
}
