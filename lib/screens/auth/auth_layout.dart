import 'package:flutter/material.dart';

/// Нэвтрэх, бүртгүүлэх дэлгэцийн нийтлэг хүрээ. Өргөн дэлгэцэд (Chrome) 400px-ээс
/// өргөсөхгүй, гар гарч ирэхэд гүйлгэгдэнэ.
class AuthLayout extends StatelessWidget {
  const AuthLayout({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.local_shipping_outlined, size: 56, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text('Карго', textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                  Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
