import 'package:flutter/material.dart';

void main() => runApp(const KargoApp());

/// Түр нүүр. Нэвтрэх дэлгэц, router дараагийн алхамд нэмэгдэнэ.
class KargoApp extends StatelessWidget {
  const KargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Карго',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: Scaffold(
        appBar: AppBar(title: const Text('Карго')),
        body: const Center(child: Text('Удахгүй')),
      ),
    );
  }
}
