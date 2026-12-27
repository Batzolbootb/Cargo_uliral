import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// `cargo-ef512` төслийн холболт. Эдгээр нь нууц биш: аль төсөл рүү холбогдохыг л
/// заана. Өгөгдлийг firestore.rules хамгаална.
FirebaseOptions get firebaseOptions => kIsWeb ? _web : _android;

const _web = FirebaseOptions(
  apiKey: 'AIzaSyAruRdwS6WJDFwv61gLgxazNKHWqNz2J4g',
  appId: '1:1066522593563:web:dcbaa9e8ca58de1370abbe',
  messagingSenderId: '1066522593563',
  projectId: 'cargo-ef512',
  authDomain: 'cargo-ef512.firebaseapp.com',
  storageBucket: 'cargo-ef512.firebasestorage.app',
);

const _android = FirebaseOptions(
  apiKey: 'AIzaSyBGrC6vBIYEe23ypS2k6xrT6H0WzwixjB0',
  appId: '1:1066522593563:android:2e5cef0e2990421d70abbe',
  messagingSenderId: '1066522593563',
  projectId: 'cargo-ef512',
  storageBucket: 'cargo-ef512.firebasestorage.app',
);
