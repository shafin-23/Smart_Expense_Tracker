import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _isReady = false;
  static String? _error;

  static bool get isReady => _isReady;
  static String? get error => _error;

  static bool get hasRealConfig {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      return options.apiKey.isNotEmpty &&
          !options.apiKey.startsWith('REPLACE_WITH_') &&
          options.projectId.isNotEmpty &&
          !options.projectId.startsWith('REPLACE_WITH_');
    } catch (_) {
      return false;
    }
  }

  static Future<void> initialize() async {
    if (_isReady) return;
    if (!hasRealConfig) {
      _error = 'Firebase is not configured yet. Run `flutterfire configure`.';
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Enable offline persistence for seamless mobile & web experience.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );

      _isReady = true;
      _error = null;
    } catch (e) {
      _isReady = false;
      _error = e.toString();
      debugPrint('Firebase initialization skipped: $e');
    }
  }
}
