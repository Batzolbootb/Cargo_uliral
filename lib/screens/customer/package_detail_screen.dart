import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/permissions.dart';
import '../../data/package_repository.dart';
import '../../models/app_user.dart';
import '../../models/cargo_package.dart';
import '../../models/package_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_packages_provider.dart';
import '../../providers/load_state.dart';
import '../../providers/package_detail_provider.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/status_timeline.dart';

/// Ачааны жин, үнэ, төлөв тус бүрт орсон огноо. «Бүртгүүлсэн» үед засах, устгах.
class PackageDetailScreen extends StatelessWidget {
  const PackageDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PackageDetailProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ачааны дэлгэрэнгүй')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: switch (detail.state) {
            Loading() => const LoadingView(),
            Failed(:final message) => ErrorView(message: message, onRetry: detail.load),
            Loaded(:final data) => _Details(data),
          },
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.details);

  final PackageDetails details;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final package = details.package;
    // Гарах дармагц user null болж, router шилжүүлэхээс өмнө нэг удаа зурагдана.
    final user = context.select<AuthProvider, AppUser?>((a) => a.user);
    final canModify = user != null && canModifyPackage(user, package);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(package.trackCode, style: theme.textTheme.titleLarge)),
                    StatusChip(package.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(package.description),
                const Divider(height: 24),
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
        ),
        const SizedBox(height: 16),
        Text('Төлөвийн түүх', style: theme.textTheme.titleMedium),
        StatusTimeline(history: details.history),
        const SizedBox(height: 16),
        if (canModify)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _edit(context, package.id),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Засах'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _delete(context, package),
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.errorContainer,
                    foregroundColor: theme.colorScheme.onErrorContainer,
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Устгах'),
                ),
              ),
            ],
          )
        else if (user != null && !user.isAdmin)
          Text(
            '«${PackageStatus.registered.label}» төлөвөөс гарсан тул засах, устгах боломжгүй',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
          ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, int id) async {
    final detail = context.read<PackageDetailProvider>();
    final saved = await context.push<bool>('/packages/$id/edit');
    if (saved == true) await detail.load();
  }

  /// Устгахын өмнө баталгаажуулна. await-ийн дараа context ашиглахгүйн тулд
  /// хэрэгтэй объектуудыг эхэлж авна.
  Future<void> _delete(BuildContext context, CargoPackage package) async {
    final packages = context.read<CustomerPackagesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ачаа устгах уу?'),
        content: Text('${package.trackCode} — ${package.description}\n\n'
            'Устгасныг буцаах боломжгүй.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await packages.delete(package.id);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Ачаа устгагдлаа')));
    if (error == null) router.pop();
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
