import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/permissions.dart';
import '../../models/app_user.dart';
import '../../models/cargo_package.dart';
import '../../models/package_details.dart';
import '../../models/package_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_packages_provider.dart';
import '../../providers/load_state.dart';
import '../../providers/package_detail_provider.dart';
import '../../widgets/package_info_card.dart';
import '../../widgets/state_views.dart';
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
        PackageInfoCard(package),
        const SizedBox(height: 16),
        Text('Төлөвийн түүх', style: theme.textTheme.titleMedium),
        StatusTimeline(history: details.history),
        const SizedBox(height: 16),
        if (canModify)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _edit(context, package.trackCode),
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

  /// Форм шинэ трак кодыг буцаана. Код өөрчлөгдсөн бол шинэ хаяг руу нь шилжинэ.
  Future<void> _edit(BuildContext context, String trackCode) async {
    final detail = context.read<PackageDetailProvider>();
    final router = GoRouter.of(context);
    final saved = await context.push<String>('/packages/$trackCode/edit');
    if (saved == null) return;
    if (saved == trackCode) {
      await detail.load();
    } else {
      router.pushReplacement('/packages/$saved');
    }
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
    final error = await packages.delete(package.trackCode);
    messenger.showSnackBar(SnackBar(content: Text(error ?? 'Ачаа устгагдлаа')));
    if (error == null) router.pop();
  }
}
