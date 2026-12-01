
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => android;

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAWCHUuURi_JRjE3DmTlQXJb8P87JAG5gU',
    appId: '1:554139632266:android:411c6078d18e749c20e373',
    messagingSenderId: '554139632266',
    projectId: 'committee-plus',
    storageBucket: 'committee-plus.firebasestorage.app',
  );
}
