import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'data/package_repository.dart';
import 'providers/auth_provider.dart';
import 'router.dart';

class KargoApp extends StatefulWidget {
  /// [auth]-ийг main()-д үүсгэж session-ийг нь сэргээсний дараа дамжуулна:
  /// ингэвэл нэвтэрсэн хэрэглэгчид нэвтрэх дэлгэц анивчихгүй.
  const KargoApp({super.key, required this.auth, required this.packages});

  final AuthProvider auth;
  final PackageRepository packages;

  @override
  State<KargoApp> createState() => _KargoAppState();
}

class _KargoAppState extends State<KargoApp> {
  late final GoRouter _router = createRouter(widget.auth);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.auth),
        // Repository өөрчлөгддөггүй тул энгийн Provider.
        Provider.value(value: widget.packages),
      ],
      child: MaterialApp.router(
        title: 'Карго',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal),
        routerConfig: _router,
      ),
    );
  }
}
