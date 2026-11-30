import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Coordinates Firebase Core and Firebase App Check initialization.
class FirebaseService {
  FirebaseService._();

  static bool _isInitialized = false;
  static bool _isAppCheckActivated = false;
  static String? _initializationError;

  static bool get isInitialized => _isInitialized;
  static String? get initializationError => _initializationError;

  /// Initializes Firebase Core (avoiding duplicate initialization) and activates
  /// Firebase App Check (using the debug provider in debug builds).
  static Future<bool> initialize({FirebaseOptions? options}) async {
    if (_isInitialized) return true;

    try {
      if (Firebase.apps.isEmpty) {
        try {
          if (options != null) {
            await Firebase.initializeApp(options: options);
          } else {
            await Firebase.initializeApp();
          }
        } on FirebaseException catch (e) {
          // Guard against native auto-initialization race conditions.
          if (e.code != 'duplicate-app') rethrow;
        }
      }

      if (!_isAppCheckActivated && kDebugMode) {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleDeviceCheckProvider(),
        );
        _isAppCheckActivated = true;
      }

      _isInitialized = true;
      _initializationError = null;
      return true;
    } on FirebaseException catch (e) {
      _isInitialized = false;
      _initializationError = 'Firebase initialization failed. Check your Firebase configuration and network connection.';
      debugPrint('FirebaseService.initialize failed (${e.code}).');
      return false;
    } catch (e) {
      _isInitialized = false;
      _initializationError = 'Firebase initialization failed. Check your Firebase configuration and network connection.';
      debugPrint('FirebaseService.initialize failed (${e.runtimeType}).');
      return false;
    }
  }
}
