import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
/// Connected to Firebase project: lib-proj-f525c
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAsJsQwbl2ltcM5wDM-ZwrL6AgVIXn6utU',
    appId: '1:246053326180:web:c75d46443f2cedb8ee3e71',
    messagingSenderId: '246053326180',
    projectId: 'lib-proj-f525c',
    authDomain: 'lib-proj-f525c.firebaseapp.com',
    storageBucket: 'lib-proj-f525c.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAsJsQwbl2ltcM5wDM-ZwrL6AgVIXn6utU',
    appId: '1:246053326180:android:c75d46443f2cedb8ee3e71',
    messagingSenderId: '246053326180',
    projectId: 'lib-proj-f525c',
    storageBucket: 'lib-proj-f525c.firebasestorage.app',
    authDomain: 'lib-proj-f525c.firebaseapp.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAsJsQwbl2ltcM5wDM-ZwrL6AgVIXn6utU',
    appId: '1:246053326180:ios:c75d46443f2cedb8ee3e71',
    messagingSenderId: '246053326180',
    projectId: 'lib-proj-f525c',
    storageBucket: 'lib-proj-f525c.firebasestorage.app',
    authDomain: 'lib-proj-f525c.firebaseapp.com',
    iosBundleId: 'com.nttf.booksphere.admin',
  );
}

