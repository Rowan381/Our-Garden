import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

Future initFirebase() async {
  if (kIsWeb) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: "AIzaSyCn_lYNDfwlt5wNQ_CUdYZM_I350DjnDxo",
        authDomain: "our-garden-d2dcf.firebaseapp.com",
        projectId: "our-garden-d2dcf",
        storageBucket: "our-garden-d2dcf.firebasestorage.app",
        messagingSenderId: "921384333583",
        appId: "1:921384333583:web:d02053e8af56b912c04e7a",
      ),
    );
  } else {
    await Firebase.initializeApp();
  }
}