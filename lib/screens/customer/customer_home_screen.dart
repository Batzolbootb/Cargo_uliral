import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/cargo_package.dart';
import '../../models/package_status.dart';
import '../../providers/customer_packages_provider.dart';
import '../../providers/load_state.dart';
import '../../widgets/package_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/user_header.dart';

/// Хэрэглэгчийн нүүр: олгогдоогүй ачааны нийт төлбөр ба өөрийн ачааны жагсаалт.
class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CustomerPackagesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Миний ачаа'), actions: const [LogoutButton()]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/packages/new'),
        icon: const Icon(Icons.add),
        label: const Text('Ачаа нэмэх'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: switch (provider.state) {
            Loading() => const LoadingView(),
            Failed(:final message) => ErrorView(message: message, onRetry: provider.load),
            Loaded(:final data) when data.isEmpty => const Column(
                children: [
                  UserHeader(),
                  Expanded(
                    child: EmptyView(
                      icon: Icons.inventory_2_outlined,
                      title: 'Ачаа алга',
                      message: 'Гадаадаас захиалсан барааныхаа трак кодыг\n'
                          '«Ачаа нэмэх» товчоор бүртгүүлнэ үү.',
                    ),
                  ),
                ],
              ),
            Loaded(:final data) => _PackageList(data),
          },
        ),
      ),
    );
  }
}

class _PackageList extends StatelessWidget {
  const _PackageList(this.packages);

  final List<CargoPackage> packages;

  @override
  Widget build(BuildContext context) {
    return ListView(
      // Доод зай: сүүлийн карт «Ачаа нэмэх» товчны ард орохгүй.
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        const UserHeader(),
        _TotalCard(packages),
        const SizedBox(height: 16),
        for (final package in packages)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PackageCard(
              package: package,
              onTap: () => context.push('/packages/${package.trackCode}'),
            ),
          ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard(this.packages);

  final List<CargoPackage> packages;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final waiting = packages.where((p) => p.status != PackageStatus.delivered).toList();
    final unweighed = waiting.where((p) => p.price == null).length;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Төлөх нийт дүн', style: theme.textTheme.labelLarge),
            Text(
              formatMoney(unpaidTotal(packages)),
              style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              '${waiting.length} ачаа олгогдоогүй'
              '${unweighed > 0 ? ' · $unweighed нь жинлэгдээгүй' : ''}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
