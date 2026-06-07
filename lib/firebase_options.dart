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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: '1:854711836346:web:0000000000000000000000',
    messagingSenderId: '854711836346',
    projectId: 'americanburger-82821',
    authDomain: 'americanburger-82821.firebaseapp.com',
    storageBucket: 'americanburger-82821.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: '1:854711836346:android:ef6d1c9ba5ddc01e006c83',
    messagingSenderId: '854711836346',
    projectId: 'americanburger-82821',
    storageBucket: 'americanburger-82821.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_MACOS_API_KEY',
    appId: '1:854711836346:ios:4ea1fe0d1817de56006c83',
    messagingSenderId: '854711836346',
    projectId: 'americanburger-82821',
    storageBucket: 'americanburger-82821.firebasestorage.app',
    iosBundleId: 'com.americanburger.americanburgerApp',
    iosClientId: '854711836346-ve10g0k6ffi7psloufifvpu3gihu8rv8.apps.googleusercontent.com',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'YOUR_IOS_MACOS_API_KEY',
    appId: '1:854711836346:ios:4ea1fe0d1817de56006c83',
    messagingSenderId: '854711836346',
    projectId: 'americanburger-82821',
    storageBucket: 'americanburger-82821.firebasestorage.app',
    iosBundleId: 'com.americanburger.americanburgerApp',
    iosClientId: '854711836346-ve10g0k6ffi7psloufifvpu3gihu8rv8.apps.googleusercontent.com',
  );
}
