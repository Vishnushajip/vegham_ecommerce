import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDoZL6qg3bzcYnC9wI1GoQjgjh7yR4DFko',
    appId: '1:674153372442:web:af684cfc3d80b8e9502aa3',
    messagingSenderId: '674153372442',
    projectId: 'vegham-904ee',
    authDomain: 'vegham-904ee.firebaseapp.com',
    storageBucket: 'vegham-904ee.firebasestorage.app',
    measurementId: 'G-JDCVDSFB3L',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDoZL6qg3bzcYnC9wI1GoQjgjh7yR4DFko',
    appId: '1:674153372442:android:f124c5c8cf238f0e502aa3',
    messagingSenderId: '674153372442',
    projectId: 'vegham-904ee',
    storageBucket: 'vegham-904ee.firebasestorage.app',
  );
}
