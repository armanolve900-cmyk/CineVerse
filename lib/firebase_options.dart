import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('DefaultFirebaseOptions no está configurado para esta plataforma.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA-QaSRAIDtCoAW6mRY1MlD6ZJ-x9abz6s',
    appId: '1:396939233460:web:6d7bae23b352db4665afe1',
    messagingSenderId: '396939233460',
    projectId: 'cineverse-app-fe5b8',
    authDomain: 'cineverse-app-fe5b8.firebaseapp.com',
    storageBucket: 'cineverse-app-fe5b8.firebasestorage.app',
  );

  // Cuando registres la app Android en Firebase Console, pega aquí su apiKey y appId de Android
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA-QaSRAIDtCoAW6mRY1MlD6ZJ-x9abz6s',
    appId: '1:396939233460:android:PENDIENTE',
    messagingSenderId: '396939233460',
    projectId: 'cineverse-app-fe5b8',
    storageBucket: 'cineverse-app-fe5b8.firebasestorage.app',
  );
}