import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/form_fields.dart';
import 'auth_layout.dart';

/// Роль сонгох талбар байхгүй: эндээс бүртгүүлсэн хүн үргэлж «Хэрэглэгч».
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading || !_formKey.currentState!.validate()) return;
    final error = await auth.register(_name.text, _phone.text, _password.text);
    // Амжилттай бол шууд нэвтэрсэн тул router нүүр рүү шилжүүлнэ.
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.select<AuthProvider, bool>((a) => a.isLoading);
    return Form(
      key: _formKey,
      child: AuthLayout(
        title: 'Бүртгүүлэх',
        children: [
          TextFormField(
            controller: _name,
            validator: validateName,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Нэр',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          PhoneField(controller: _phone),
          const SizedBox(height: 12),
          PasswordField(controller: _password, onSubmitted: _submit),
          const SizedBox(height: 24),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(label: 'Бүртгүүлэх', loading: loading, onPressed: _submit),
          const SizedBox(height: 8),
          TextButton(
            onPressed: loading ? null : () => context.go('/login'),
            child: const Text('Бүртгэлтэй юу? Нэвтрэх'),
          ),
        ],
      ),
    );
  }
}
