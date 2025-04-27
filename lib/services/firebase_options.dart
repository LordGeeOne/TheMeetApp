import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default Firebase configuration options for the current platform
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
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyARqy45hGTc5-0aJmmEmP8gvFjNN7aJxo8',
    appId: '1:593247906957:web:bd8dbc3b1804fcf9cd86c4',
    messagingSenderId: '593247906957',
    projectId: 'themeetapp-el',
    authDomain: 'themeetapp-el.firebaseapp.com',
    storageBucket: 'themeetapp-el.appspot.com',
    measurementId: 'G-7617F95B2F',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyARqy45hGTc5-0aJmmEmP8gvFjNN7aJxo8',
    appId: '1:593247906957:android:448e8e1b07c2f7d9cd86c4',
    messagingSenderId: '593247906957',
    projectId: 'themeetapp-el',
    storageBucket: 'themeetapp-el.appspot.com',
    androidPackageName: 'com.echoless.the_meet_app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyARqy45hGTc5-0aJmmEmP8gvFjNN7aJxo8',
    appId: '1:593247906957:ios:62d9e59724e6c975cd86c4',
    messagingSenderId: '593247906957',
    projectId: 'themeetapp-el',
    storageBucket: 'themeetapp-el.appspot.com',
    iosClientId:
        '593247906957-0vt2r5dkui7ja18drciuim094tm7cdb5.apps.googleusercontent.com',
    iosBundleId: 'com.echoless.theMeetApp',
  );
}
