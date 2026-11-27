import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/errors/app_exception.dart';
import '../models/recipe.dart';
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
        'Failed to save recipe: ${e.message ?? e.code}',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw StorageException('Failed to save recipe: $e');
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
        'Failed to remove recipe: ${e.message ?? e.code}',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      throw StorageException('Failed to remove recipe: $e');
    }
  }
}
