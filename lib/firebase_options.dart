import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for project `salon-a1ff9` (Spark free plan).
/// Supports Web and Android out of the box.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCnJ7oGYHV_zVQZSfLPxElI7YGGyD1y3VY',
    appId: '1:596676327969:web:5fa1748825f562d54b0160',
    messagingSenderId: '596676327969',
    projectId: 'salon-a1ff9',
    authDomain: 'salon-a1ff9.firebaseapp.com',
    storageBucket: 'salon-a1ff9.firebasestorage.app',
    measurementId: 'G-D1L8DCT1P3',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDZ0gzjuL-z9gz0E6r6qI8c5hY88OKjZ4g',
    appId: '1:596676327969:android:22ba3e6e267c3b4e4b0160',
    messagingSenderId: '596676327969',
    projectId: 'salon-a1ff9',
    storageBucket: 'salon-a1ff9.firebasestorage.app',
  );
}
