import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration for the `kolo-portfolio` project.
///
/// These values identify the project; they are not secrets. Access is
/// controlled by Firestore security rules (firestore/firestore.rules) and
/// App Check. In Google Cloud, restrict each API key to its app (Android
/// package + signing SHA, iOS bundle ID, web referrer).
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError('Kolo runs on iOS, Android and the web.'),
    };
  }

  static const web = FirebaseOptions(
    apiKey: 'AIzaSyC7HGgCyeBaG5xpEmfPPZYfmSAhpyDI6K0',
    appId: '1:964020726371:web:eef7350fc42d9d762aa656',
    messagingSenderId: '964020726371',
    projectId: 'kolo-portfolio',
    authDomain: 'kolo-portfolio.firebaseapp.com',
    storageBucket: 'kolo-portfolio.firebasestorage.app',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyDbcqZ3_oskedJ51AAx3wNJqFF44YZhGqI',
    appId: '1:964020726371:android:c3218a39ca8601162aa656',
    messagingSenderId: '964020726371',
    projectId: 'kolo-portfolio',
    storageBucket: 'kolo-portfolio.firebasestorage.app',
    androidClientId:
        '964020726371-p5qcpmgkmq35h5rn4o8esna5oclmvtuk.apps.googleusercontent.com',
  );

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyA2NSPxQbdUjo8MeioNDaWaaGHkTg1lYLE',
    appId: '1:964020726371:ios:c6b1f06ec52b4a3d2aa656',
    messagingSenderId: '964020726371',
    projectId: 'kolo-portfolio',
    storageBucket: 'kolo-portfolio.firebasestorage.app',
    iosBundleId: 'com.portfolio.kolo',
    iosClientId:
        '964020726371-47q8ehhhi14qkrsturubdr8ah15epjoi.apps.googleusercontent.com',
  );
}
