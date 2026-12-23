import 'package:flutter/material.dart';

import '../../widgets/user_header.dart';

/// Админы нүүр. Хэрэглэгч /admin руу шууд очвол router буцаана.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Бүх ачаа'), actions: const [LogoutButton()]),
      body: const Column(children: [UserHeader()]),
    );
  }
}
