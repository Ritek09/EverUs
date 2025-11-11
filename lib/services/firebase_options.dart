// File: lib/firebase_options.dart
// Note: You'll need to replace the placeholder values with your actual Firebase project values

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
              'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // TODO: Replace these with your actual Firebase project values
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyABC123YourWebAPIKeyReplaceThis',
    appId: '1:123456789012:web:abc123def456ghi789',
    messagingSenderId: '123456789012',
    projectId: 'mca-dating-app',
    authDomain: 'mca-dating-app.firebaseapp.com',
    storageBucket: 'mca-dating-app.appspot.com',
    measurementId: 'G-XXXXXXXXXX',
  );

  // TODO: Replace these with your actual Firebase project values
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDEF456YourAndroidAPIKeyReplaceThis',
    appId: '1:123456789012:android:abc123def456ghi789',
    messagingSenderId: '123456789012',
    projectId: 'mca-dating-app',
    storageBucket: 'mca-dating-app.appspot.com',
  );

  // TODO: Replace these with your actual Firebase project values
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyGHI789YourIOSAPIKeyReplaceThis',
    appId: '1:123456789012:ios:abc123def456ghi789',
    messagingSenderId: '123456789012',
    projectId: 'mca-dating-app',
    storageBucket: 'mca-dating-app.appspot.com',
    iosClientId: '123456789012-abc123def456ghi789.apps.googleusercontent.com',
    iosBundleId: 'com.example.mca',
  );

  // TODO: Replace these with your actual Firebase project values
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyJKL012YourMacOSAPIKeyReplaceThis',
    appId: '1:123456789012:ios:abc123def456ghi789',
    messagingSenderId: '123456789012',
    projectId: 'mca-dating-app',
    storageBucket: 'mca-dating-app.appspot.com',
    iosClientId: '123456789012-abc123def456ghi789.apps.googleusercontent.com',
    iosBundleId: 'com.example.mca',
  );

  // TODO: Replace these with your actual Firebase project values
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyMNO345YourWindowsAPIKeyReplaceThis',
    appId: '1:123456789012:web:abc123def456ghi789',
    messagingSenderId: '123456789012',
    projectId: 'mca-dating-app',
    authDomain: 'mca-dating-app.firebaseapp.com',
    storageBucket: 'mca-dating-app.appspot.com',
    measurementId: 'G-XXXXXXXXXX',
  );
}