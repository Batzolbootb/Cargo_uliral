import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/form_fields.dart';
import 'auth_layout.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading || !_formKey.currentState!.validate()) return;
    final error = await auth.login(_phone.text, _password.text);
    // Амжилттай бол router нүүр рүү шилжүүлж, энэ дэлгэц хаагдсан байна.
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.select<AuthProvider, bool>((a) => a.isLoading);
    return Form(
      key: _formKey,
      child: AuthLayout(
        title: 'Нэвтрэх',
        children: [
          PhoneField(controller: _phone),
          const SizedBox(height: 12),
          PasswordField(controller: _password, onSubmitted: _submit),
          const SizedBox(height: 24),
          if (_error != null) FormErrorText(_error!),
          SubmitButton(label: 'Нэвтрэх', loading: loading, onPressed: _submit),
          const SizedBox(height: 8),
          TextButton(
            onPressed: loading ? null : () => context.go('/register'),
            child: const Text('Бүртгэлгүй юу? Бүртгүүлэх'),
          ),
        ],
      ),
    );
  }
}
