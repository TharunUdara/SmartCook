import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/recipe.dart';
import '../../../services/firestore_service.dart';
import '../../authentication/providers/auth_provider.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

final savedRecipesStreamProvider = StreamProvider<List<Recipe>>((ref) {
  final userAsync = ref.watch(authStateProvider);
  final user = userAsync.value;
  if (user == null) {
    return Stream<List<Recipe>>.value(const []);
  }
  return ref.watch(firestoreServiceProvider).watchSavedRecipes(user.uid);
});

class SavedSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final savedSearchQueryProvider =
    NotifierProvider<SavedSearchQueryNotifier, String>(
  SavedSearchQueryNotifier.new,
);

final filteredSavedRecipesProvider = Provider<AsyncValue<List<Recipe>>>((ref) {
  final savedAsync = ref.watch(savedRecipesStreamProvider);
  final query = ref.watch(savedSearchQueryProvider).trim().toLowerCase();

  return savedAsync.whenData((recipes) {
    if (query.isEmpty) return recipes;
    return recipes.where((recipe) {
      return recipe.name.toLowerCase().contains(query) ||
          recipe.description.toLowerCase().contains(query) ||
          recipe.category.toLowerCase().contains(query);
    }).toList();
  });
});

enum SaveToggleOutcome { saved, removed, alreadySaved, failed }

class SavedRecipeActionsNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<SaveToggleOutcome> toggleSave(
    Recipe recipe, {
    required bool isCurrentlySaved,
  }) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      state = AsyncError(
        StateError('Sign in to save recipes to your cloud library.'),
        StackTrace.current,
      );
      return SaveToggleOutcome.failed;
    }

    var outcome = SaveToggleOutcome.failed;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(firestoreServiceProvider);
      if (isCurrentlySaved) {
        await service.removeRecipe(userId: user.uid, recipeId: recipe.id);
        outcome = SaveToggleOutcome.removed;
      } else {
        final saveResult =
            await service.saveRecipe(userId: user.uid, recipe: recipe);
        outcome = saveResult == SaveRecipeOutcome.alreadySaved
            ? SaveToggleOutcome.alreadySaved
            : SaveToggleOutcome.saved;
      }
    });
    return state.hasError ? SaveToggleOutcome.failed : outcome;
  }

  Future<bool> removeRecipe(String recipeId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return false;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(firestoreServiceProvider)
          .removeRecipe(userId: user.uid, recipeId: recipeId);
    });
    return !state.hasError;
  }
}

final savedRecipeActionsProvider =
    NotifierProvider<SavedRecipeActionsNotifier, AsyncValue<void>>(
  SavedRecipeActionsNotifier.new,
);
