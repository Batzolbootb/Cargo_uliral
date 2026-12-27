import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/app_exception.dart';
import '../../core/validators.dart';
import '../../providers/customer_packages_provider.dart';
import '../../widgets/form_fields.dart';
import '../../widgets/state_views.dart';

/// Ачаа нэмэх ([trackCode] null) эсвэл засах форм.
/// Амжилттай бол хадгалсан трак кодтой хаагдана — дэлгэрэнгүй дэлгэц үүгээр шинэчлэгдэнэ.
class PackageFormScreen extends StatefulWidget {
  const PackageFormScreen({super.key, this.trackCode});

  final String? trackCode;

  @override
  State<PackageFormScreen> createState() => _PackageFormScreenState();
}

class _PackageFormScreenState extends State<PackageFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _trackCode = TextEditingController();
  final _description = TextEditingController();
  late final Future<void> _initial;
  String? _error;

  bool get _isEdit => widget.trackCode != null;

  @override
  void initState() {
    super.initState();
    // build() олон удаа дуудагддаг тул ачааллыг энд нэг удаа эхлүүлнэ.
    _initial = _isEdit ? _fill(widget.trackCode!) : Future.value();
  }

  /// Засах үед одоогийн утгуудыг формд бөглөнө.
  Future<void> _fill(String trackCode) async {
    final package = await context.read<CustomerPackagesProvider>().findForEdit(trackCode);
    _trackCode.text = package.trackCode;
    _description.text = package.description;
  }

  @override
  void dispose() {
    _trackCode.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final packages = context.read<CustomerPackagesProvider>();
    if (packages.isSaving || !_formKey.currentState!.validate()) return;
    final error = _isEdit
        ? await packages.edit(widget.trackCode!, _trackCode.text, _description.text)
        : await packages.add(_trackCode.text, _description.text);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isEdit ? 'Өөрчлөлт хадгалагдлаа' : 'Ачаа бүртгэгдлээ')),
    );
    context.pop(normalizeTrackCode(_trackCode.text));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ачаа засах' : 'Ачаа нэмэх')),
      body: FutureBuilder<void>(
        future: _initial,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return const LoadingView();
          if (snapshot.hasError) return ErrorView(message: messageOf(snapshot.error!));
          return _buildForm(context);
        },
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final saving = context.select<CustomerPackagesProvider, bool>((p) => p.isSaving);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _trackCode,
                validator: validateTrackCode,
                autofocus: !_isEdit,
                maxLength: 20,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [_UpperCaseFormatter()],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Трак код',
                  helperText: '8–20 тэмдэгт: латин үсэг ба тоо',
                  prefixIcon: Icon(Icons.qr_code_2),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                validator: validateDescription,
                maxLength: 200,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Барааны тайлбар',
                  hintText: 'Жишээ: Пүүз, 2 хос',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                ),
              ),
              const SizedBox(height: 24),
              if (_error != null) FormErrorText(_error!),
              SubmitButton(
                label: _isEdit ? 'Хадгалах' : 'Бүртгүүлэх',
                loading: saving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Бичсэн үсгийг шууд том болгоно. Хадгалахдаа repository мөн том болгодог.
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
