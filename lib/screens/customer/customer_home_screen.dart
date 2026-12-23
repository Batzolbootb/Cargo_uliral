import 'package:flutter/material.dart';

import '../../widgets/user_header.dart';

/// Хэрэглэгчийн нүүр.
class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Миний ачаа'), actions: const [LogoutButton()]),
      body: const Column(children: [UserHeader()]),
    );
  }
}
