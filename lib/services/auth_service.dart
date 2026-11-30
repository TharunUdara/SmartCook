import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors/app_exception.dart';
import '../models/user_profile.dart';
import 'firebase_service.dart';

/// Handles Firebase Authentication and user profile persistence.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _firestoreOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseAuth? get _auth {
    if (_authOverride != null) return _authOverride;
    if (!FirebaseService.isInitialized) return null;
    return FirebaseAuth.instance;
  }

  FirebaseFirestore? get _firestore {
    if (_firestoreOverride != null) return _firestoreOverride;
    if (!FirebaseService.isInitialized) return null;
    return FirebaseFirestore.instance;
  }

  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return Stream<User?>.value(null);
    return auth.authStateChanges();
  }

  User? get currentUser => _auth?.currentUser;

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = _requireAuth();
    try {
      return await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } catch (_) {
      throw const AuthFailureException('Sign in failed. Please try again.');
    }
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final auth = _requireAuth();
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(displayName.trim());
        await _upsertUserProfile(
          UserProfile(
            uid: user.uid,
            email: email.trim(),
            displayName: displayName.trim(),
            isAnonymous: false,
            createdAt: DateTime.now(),
          ),
        );
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } catch (_) {
      throw const AuthFailureException(
        'Registration failed. Please try again.',
      );
    }
  }

  Future<UserCredential> signInAnonymously() async {
    final auth = _requireAuth();
    try {
      final credential = await auth.signInAnonymously();
      final user = credential.user;
      if (user != null) {
        await _upsertUserProfile(
          UserProfile(
            uid: user.uid,
            email: '',
            displayName: 'Guest Chef',
            isAnonymous: true,
            createdAt: DateTime.now(),
          ),
        );
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapAuthError(e.code), code: e.code);
    } catch (_) {
      throw const AuthFailureException(
        'Guest sign-in failed. Please try again.',
      );
    }
  }

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    await auth.signOut();
  }

  Future<void> _upsertUserProfile(UserProfile profile) async {
    final db = _firestore;
    if (db == null) return;
    await db
        .collection('users')
        .doc(profile.uid)
        .set(profile.toFirestoreMap(), SetOptions(merge: true));
  }

  FirebaseAuth _requireAuth() {
    final auth = _auth;
    if (auth == null) {
      throw const AuthFailureException(
        'Firebase is not configured. Run "flutterfire configure" to enable authentication.',
        code: 'firebase-not-configured',
      );
    }
    return auth;
  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'The email address is badly formatted.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
