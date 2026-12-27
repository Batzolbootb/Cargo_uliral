import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/pricing.dart';
import '../../core/status_rules.dart';
import '../../core/validators.dart';
import '../../models/cargo_package.dart';
import '../../models/package_details.dart';
import '../../models/package_status.dart';
import '../../providers/admin_packages_provider.dart';
import '../../providers/load_state.dart';
import '../../providers/package_detail_provider.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/package_info_card.dart';
import '../../widgets/state_views.dart';
import '../../widgets/status_timeline.dart';

/// Админы дэлгэрэнгүй: эзэн, жин бүртгэх, төлөв урагшлуулах, түүх.
class AdminPackageScreen extends StatelessWidget {
  const AdminPackageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<PackageDetailProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ачаа удирдах')),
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
    final package = details.package;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        PackageInfoCard(package, showOwner: true),
        const SizedBox(height: 16),
        if (weighingError(package.status) == null) ...[
          _WeightForm(package),
          const SizedBox(height: 16),
        ],
        if (package.status.next case final next?) _NextStatusButton(package, next),
        const SizedBox(height: 16),
        Text('Төлөвийн түүх', style: Theme.of(context).textTheme.titleMedium),
        StatusTimeline(history: details.history),
      ],
    );
  }
}

/// Өмнөх мэдэгдлийг хааж шинийг харуулна: дараалалд орвол хуучин төлөв хоцорч гарна.
void _showMessage(ScaffoldMessengerState messenger, String message) => messenger
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Жин бичих зуур үнэ нь шууд бодогдож харагдана. Хадгалах үнийг repository дахин бодно.
class _WeightForm extends StatefulWidget {
  const _WeightForm(this.package);

  final CargoPackage package;

  @override
  State<_WeightForm> createState() => _WeightFormState();
}

class _WeightFormState extends State<_WeightForm> {
  final _formKey = GlobalKey<FormState>();
  late final _weight = TextEditingController(
    text: switch (widget.package.weightGrams) {
      final grams? => formatKg(grams),
      null => '',
    },
  );

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final packages = context.read<AdminPackagesProvider>();
    if (packages.isSaving || !_formKey.currentState!.validate()) return;
    final detail = context.read<PackageDetailProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final error = await packages.recordWeight(widget.package.trackCode, _weight.text);
    _showMessage(messenger, error ?? 'Жин бүртгэгдлээ');
    await detail.load();
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.select<AdminPackagesProvider, bool>((p) => p.isSaving);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder(
            valueListenable: _weight,
            builder: (context, value, child) {
              final grams =
                  validateWeight(value.text) == null ? parseWeightGrams(value.text) : null;
              return TextFormField(
                controller: _weight,
                validator: validateWeight,
                // Алдаа гарсны дараа засаж бичихэд шууд арилж, үнэ буцаж харагдана.
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Жин',
                  suffixText: 'кг',
                  prefixIcon: const Icon(Icons.scale_outlined),
                  helperText: grams == null
                      ? '0-ээс их, 1000 кг хүртэл'
                      : 'Үнэ: ${formatMoney(calculatePrice(grams))}',
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          SubmitButton(label: 'Жин хадгалах', loading: saving, onPressed: _submit),
        ],
      ),
    );
  }
}

/// Зөвхөн дараагийн шат руу. Дүрэм зөвшөөрөхгүй бол товч идэвхгүй, шалтгаан нь доор нь.
class _NextStatusButton extends StatelessWidget {
  const _NextStatusButton(this.package, this.next);

  final CargoPackage package;
  final PackageStatus next;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saving = context.select<AdminPackagesProvider, bool>((p) => p.isSaving);
    final error =
        transitionError(from: package.status, to: next, weightGrams: package.weightGrams);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.tonalIcon(
          onPressed: saving || error != null ? null : () => _advance(context),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.arrow_forward),
          label: Text('«${next.label}» болгох'),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ),
      ],
    );
  }

  /// Төлөв буцдаггүй тул баталгаажуулна. Жин, үнийг хамт харуулна: шилжсэний дараа
  /// жинг засах боломжгүй.
  Future<void> _advance(BuildContext context) async {
    final packages = context.read<AdminPackagesProvider>();
    final detail = context.read<PackageDetailProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final weighed = switch ((package.weightGrams, package.price)) {
      (final grams?, final price?) => '\n${formatWeight(grams)} · ${formatMoney(price)}',
      _ => '',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('«${next.label}» болгох уу?'),
        content: Text('${package.trackCode} — ${package.ownerName}$weighed\n\n'
            'Төлөвийг буцаах боломжгүй.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Тийм'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await packages.changeStatus(package.trackCode, next);
    _showMessage(messenger, error ?? 'Төлөв: ${next.label}');
    // Алдаа гарсан ч дахин уншина: өөр газраас төлөв солигдсон байж болно.
    await detail.load();
  }
}
