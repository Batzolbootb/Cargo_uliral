import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';

/// Нэвтэрсэн хүний нэр, утас, роль.
class UserHeader extends StatelessWidget {
  const UserHeader({super.key});

  @override
  Widget build(BuildContext context) {
    // Гарах дармагц user null болж, router шилжүүлэхээс өмнө нэг удаа зурагдана.
    final user = context.select<AuthProvider, AppUser?>((a) => a.user);
    if (user == null) return const SizedBox.shrink();
    return ListTile(
      leading: CircleAvatar(child: Text(user.name.characters.first.toUpperCase())),
      title: Text(user.name),
      subtitle: Text('${user.phone} · ${user.role.label}'),
    );
  }
}

/// AppBar-ын «Гарах» товч.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Гарах',
      icon: const Icon(Icons.logout),
      onPressed: () => context.read<AuthProvider>().logout(),
    );
  }
}
