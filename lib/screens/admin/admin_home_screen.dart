import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/package_status.dart';
import '../../providers/admin_packages_provider.dart';
import '../../providers/load_state.dart';
import '../../widgets/package_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/user_header.dart';

/// Админы нүүр: бүх ачаа, хайлт, төлвийн шүүлт ба тоо.
/// Хэрэглэгч /admin руу шууд очвол router буцаана.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminPackagesProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Бүх ачаа'), actions: [
        IconButton(
          tooltip: 'Шинэчлэх',
          icon: const Icon(Icons.refresh),
          onPressed: provider.load,
        ),
        const LogoutButton(),
      ]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          // Хайлт, шүүлт ачаалж буй, алдаа, хоосон үед ч дээрээ үлдэнэ.
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: UserHeader()),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(child: _SearchField(onChanged: provider.search)),
              ),
              const SliverPadding(
                padding: EdgeInsets.all(16),
                sliver: SliverToBoxAdapter(child: _StatusFilter()),
              ),
              switch (provider.state) {
                Loading() => const SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadingView(),
                  ),
                Failed(:final message) => SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorView(message: message, onRetry: provider.load),
                  ),
                Loaded(:final data) when data.packages.isEmpty => SliverFillRemaining(
                    hasScrollBody: false,
                    child: provider.isFiltered
                        ? const EmptyView(
                            icon: Icons.search_off,
                            title: 'Илэрц алга',
                            message: 'Хайлт эсвэл төлвийн шүүлтээ өөрчилж үзнэ үү.',
                          )
                        : const EmptyView(
                            icon: Icons.inventory_2_outlined,
                            title: 'Ачаа алга',
                            message: 'Хэрэглэгч ачаа бүртгүүлэхэд энд харагдана.',
                          ),
                  ),
                Loaded(:final data) => SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList.separated(
                      // Цааш ачаа байвал жагсаалтын төгсгөлд товч нэмнэ.
                      itemCount: data.packages.length + (data.hasMore ? 1 : 0),
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        if (index == data.packages.length) {
                          return TextButton(
                            onPressed: provider.loadMore,
                            child: const Text('Цааш үзэх'),
                          );
                        }
                        final package = data.packages[index];
                        return PackageCard(
                          package: package,
                          showOwner: true,
                          onTap: () => context.push('/admin/packages/${package.trackCode}'),
                        );
                      },
                    ),
                  ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    // clear() нь TextField.onChanged-ийг дууддаггүй.
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: 'Трак код эсвэл эзний утас',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          tooltip: 'Цэвэрлэх',
          icon: const Icon(Icons.clear),
          onPressed: _clear,
        ),
      ),
    );
  }
}

/// Төлөв бүрийн товч: тоог нь харуулж, дарахад шүүнэ.
class _StatusFilter extends StatelessWidget {
  const _StatusFilter();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminPackagesProvider>();
    // Ачаалж дуусаагүй эсвэл алдаатай үед тоо мэдэгдэхгүй: 0 гэж худал харуулахгүй.
    final counts = switch (provider.state) {
      Loaded(:final data) => data.counts,
      _ => null,
    };
    final total = counts?.values.fold(0, (sum, count) => sum + count);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(provider, null, 'Бүгд', total),
        for (final status in PackageStatus.values)
          _chip(provider, status, status.label, counts?[status]),
      ],
    );
  }

  Widget _chip(AdminPackagesProvider provider, PackageStatus? status, String label, int? count) =>
      ChoiceChip(
        label: Text(count == null ? label : '$label · $count'),
        selected: provider.status == status,
        onSelected: (_) => provider.filterBy(status),
      );
}
