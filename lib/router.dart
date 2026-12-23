import 'package:go_router/go_router.dart';

import 'models/app_user.dart';
import 'providers/auth_provider.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/customer/customer_home_screen.dart';

///   /login, /register   нэвтрээгүй хүн
///   /                   хэрэглэгчийн нүүр
///   /admin              админы нүүр (/admin/... бүгд админых)
GoRouter createRouter(AuthProvider auth) => GoRouter(
      initialLocation: homeOf(auth.user),
      refreshListenable: auth,
      redirect: (context, state) => redirectFor(auth.user, state.uri.path),
      routes: [
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
        GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
        GoRoute(path: '/', builder: (context, state) => const CustomerHomeScreen()),
        GoRoute(path: '/admin', builder: (context, state) => const AdminHomeScreen()),
      ],
    );

const _guestPaths = {'/login', '/register'};

String homeOf(AppUser? user) => switch (user) {
      null => '/login',
      AppUser(isAdmin: true) => '/admin',
      _ => '/',
    };

/// Хаашаа буцаахыг заана, болох бол null. Товч нуух хангалтгүй: хаягийн мөрөнд
/// замыг шууд бичсэн ч энд шалгагдана.
String? redirectFor(AppUser? user, String path) {
  final isGuestPath = _guestPaths.contains(path);
  if (user == null) return isGuestPath ? null : '/login';
  if (isGuestPath) return homeOf(user);

  final isAdminPath = path == '/admin' || path.startsWith('/admin/');
  // Хэрэглэгч админы зам руу, админ хэрэглэгчийн зам руу орохгүй.
  if (isAdminPath != user.isAdmin) return homeOf(user);
  return null;
}
