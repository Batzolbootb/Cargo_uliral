import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'data/package_repository.dart';
import 'models/app_user.dart';
import 'providers/admin_packages_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/customer_packages_provider.dart';
import 'providers/package_detail_provider.dart';
import 'screens/admin/admin_home_screen.dart';
import 'screens/admin/admin_package_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/customer/customer_home_screen.dart';
import 'screens/customer/package_detail_screen.dart';
import 'screens/customer/package_form_screen.dart';

///   /login, /register   нэвтрээгүй хүн
///   /                   хэрэглэгчийн нүүр         ┐
///   /packages/new       ачаа нэмэх                │ хэрэглэгчийн хэсэг
///   /packages/:id       дэлгэрэнгүй, түүх         │ (ShellRoute)
///   /packages/:id/edit  засах                     ┘
///   /admin              админы нүүр               ┐ админы хэсэг (ShellRoute);
///   /admin/packages/:id жин, төлөв, түүх          ┘ /admin/... бүгд админых
GoRouter createRouter(AuthProvider auth) => GoRouter(
      initialLocation: homeOf(auth.user),
      refreshListenable: auth,
      redirect: (context, state) => redirectFor(auth.user, state.uri.path),
      routes: [
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
        GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
        // Хэрэглэгчийн бүх дэлгэц нэг CustomerPackagesProvider-ийг хуваалцана.
        // Нэвтэрсэн хэрэглэгчтэй үүсч, гарахад (router /login руу шилжихэд) устна.
        ShellRoute(
          builder: (context, state, child) => ChangeNotifierProvider(
            create: (context) =>
                CustomerPackagesProvider(context.read<PackageRepository>(), auth.user!)..load(),
            child: child,
          ),
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const CustomerHomeScreen(),
              routes: [
                // 'new' нь ':id'-аас өмнө: үгүй бол 'new'-г id гэж ойлгоно.
                GoRoute(
                  path: 'packages/new',
                  builder: (context, state) => const PackageFormScreen(),
                ),
                GoRoute(
                  path: 'packages/:id',
                  builder: (context, state) =>
                      _withDetail(auth, state, const PackageDetailScreen()),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) =>
                          PackageFormScreen(key: ValueKey(_idOf(state)), packageId: _idOf(state)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        // Админы жагсаалт, дэлгэрэнгүй нэг AdminPackagesProvider-ийг хуваалцана:
        // төлөв солиод буцахад жагсаалт, тоо шинэчлэгдсэн, хайлт хэвээр байна.
        ShellRoute(
          builder: (context, state, child) => ChangeNotifierProvider(
            create: (context) =>
                AdminPackagesProvider(context.read<PackageRepository>(), auth.user!)..load(),
            child: child,
          ),
          routes: [
            GoRoute(
              path: '/admin',
              builder: (context, state) => const AdminHomeScreen(),
              routes: [
                GoRoute(
                  path: 'packages/:id',
                  builder: (context, state) =>
                      _withDetail(auth, state, const AdminPackageScreen()),
                ),
              ],
            ),
          ],
        ),
      ],
    );

/// Нэг ачааны дэлгэцэд PackageDetailProvider өгнө.
///
/// go_router хуудсыг загвараар нь (`packages/:id`) таньдаг тул хаягаар өөр id руу
/// шилжихэд хуудас дахин ашиглагдана. key: id солигдвол provider, формын State
/// шинээр үүснэ — хуучин ачаа харагдахгүй.
Widget _withDetail(AuthProvider auth, GoRouterState state, Widget screen) =>
    ChangeNotifierProvider(
      key: ValueKey(_idOf(state)),
      create: (context) =>
          PackageDetailProvider(context.read<PackageRepository>(), auth.user!, _idOf(state))
            ..load(),
      child: screen,
    );

const _guestPaths = {'/login', '/register'};

/// Тоо биш бол -1: тийм ачаа байхгүй тул дэлгэц «олдсонгүй» гэж харуулна.
int _idOf(GoRouterState state) => int.tryParse(state.pathParameters['id'] ?? '') ?? -1;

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
