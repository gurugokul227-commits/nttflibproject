import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';

class FirebaseConfig {
  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;
  static String? _initializationError;
  static String? get initializationError => _initializationError;

  static FirebaseOptions get currentPlatform => DefaultFirebaseOptions.currentPlatform;

  static Future<bool> initialize() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _isInitialized = true;
        if (kDebugMode) {
          print('[Firebase] ✅ Firebase already initialized for project: ${Firebase.app().options.projectId}');
        }
        return true;
      }

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isInitialized = true;
      if (kDebugMode) {
        print('[Firebase] ✅ Successfully connected to Firebase project: ${DefaultFirebaseOptions.currentPlatform.projectId}');
      }
      return true;
    } catch (e) {
      _initializationError = e.toString();
      if (kDebugMode) {
        print('[Firebase] ❌ Initialization error: $e');
      }
      return false;
    }
  }
}
