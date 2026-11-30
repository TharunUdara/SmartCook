import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/avatar_constants.dart';
import '../core/errors/app_exception.dart';
import '../models/recipe.dart';
import '../models/user_profile.dart';
import 'firebase_service.dart';

enum SaveRecipeOutcome { saved, alreadySaved }

/// Manages user-scoped saved recipes in Cloud Firestore under `users/{userId}/savedRecipes/{recipeId}`.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore? get _db {
    if (_firestoreOverride != null) return _firestoreOverride;
    if (!FirebaseService.isInitialized) return null;
    return FirebaseFirestore.instance;
  }

  CollectionReference<Map<String, dynamic>> _savedRecipesRef(String userId) {
    final db = _db;
    if (db == null) {
      throw const StorageException(
        'Cloud storage is unavailable because Firebase is not configured.',
        code: 'firebase-not-configured',
        isRetryable: false,
      );
    }
    return db.collection('users').doc(userId).collection('savedRecipes');
  }

  /// Streams the authenticated user's saved recipes ordered by newest first.
  Stream<List<Recipe>> watchSavedRecipes(String userId) {
    if (_db == null) {
      return Stream<List<Recipe>>.value(const []);
    }

    return _savedRecipesRef(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Recipe.fromFirestore).toList());
  }

  /// Saves a recipe under `users/{userId}/savedRecipes/{recipeId}`, preventing duplicates.
  /// Returns [SaveRecipeOutcome.alreadySaved] if the recipe already exists.
  Future<SaveRecipeOutcome> saveRecipe({
    required String userId,
    required Recipe recipe,
  }) async {
    try {
      final ref = _savedRecipesRef(userId);
      final docRef = ref.doc(recipe.id);
      final existing = await docRef.get();
      if (existing.exists) {
        return SaveRecipeOutcome.alreadySaved;
      }

      // Also guard against duplicate recipe names for the same user.
      final duplicateByName = await ref
          .where('recipeName', isEqualTo: recipe.name)
          .limit(1)
          .get();
      if (duplicateByName.docs.isNotEmpty) {
        return SaveRecipeOutcome.alreadySaved;
      }

      await docRef.set(recipe.toFirestoreMap());
      return SaveRecipeOutcome.saved;
    } on FirebaseException catch (e) {
      throw StorageException(
        'Could not save this recipe. Please try again.',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const StorageException(
        'Could not save this recipe. Please try again.',
      );
    }
  }

  DocumentReference<Map<String, dynamic>> _userDocRef(String userId) {
    final db = _db;
    if (db == null) {
      throw const StorageException(
        'Cloud storage is unavailable because Firebase is not configured.',
        code: 'firebase-not-configured',
        isRetryable: false,
      );
    }
    return db.collection('users').doc(userId);
  }

  /// Streams the authenticated user's profile document from `users/{userId}`.
  Stream<UserProfile?> watchUserProfile(String userId) {
    if (_db == null) {
      return Stream<UserProfile?>.value(null);
    }
    return _userDocRef(userId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromFirestore(doc);
    });
  }

  /// Persists a validated [avatarId] on `users/{userId}`.
  Future<void> updateUserAvatar({
    required String userId,
    required String avatarId,
  }) async {
    if (!AvatarConstants.isValidAvatarId(avatarId)) {
      throw const StorageException(
        'Invalid avatar selection. Please choose one of the available avatars.',
        code: 'invalid-avatar',
        isRetryable: false,
      );
    }
    try {
      await _userDocRef(userId)
          .set({'avatarId': avatarId}, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw StorageException(
        'Could not update your profile avatar. Please try again.',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const StorageException(
        'Could not update your profile avatar. Please try again.',
      );
    }
  }

  /// Removes a saved recipe for the given user.
  Future<void> removeRecipe({
    required String userId,
    required String recipeId,
  }) async {
    try {
      await _savedRecipesRef(userId).doc(recipeId).delete();
    } on FirebaseException catch (e) {
      throw StorageException(
        'Could not remove this recipe. Please try again.',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (_) {
      throw const StorageException(
        'Could not remove this recipe. Please try again.',
      );
    }
  }
}
