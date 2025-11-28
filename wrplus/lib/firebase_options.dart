import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions have not been configured for linux/windows/android yet.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyD7ySn9oYHf3vBTXfQ0wlasM16PNZ0flXs",
  authDomain: "wr-plus-dln47.firebaseapp.com",
  projectId: "wr-plus-dln47",
  storageBucket: "wr-plus-dln47.firebasestorage.app",
  messagingSenderId: "344887262772",
  appId: "1:344887262772:web:a133ccf1edaf5e707d1461",
  measurementId: "G-6HLTNEZVKS"
  );
}