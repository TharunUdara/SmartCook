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

enum SavedRecipeFilter {
  all('All'),
  quick('Quick (<30m)'),
  highProtein('High Protein'),
  lowCarb('Low Carb'),
  vegetarian('Vegetarian'),
  keto('Keto');

  const SavedRecipeFilter(this.label);
  final String label;
}

enum SavedRecipeSort {
  newest('Newest'),
  quickest('Quickest'),
  alphabetical('A–Z');

  const SavedRecipeSort(this.label);
  final String label;
}

class SavedFilterNotifier extends Notifier<SavedRecipeFilter> {
  @override
  SavedRecipeFilter build() => SavedRecipeFilter.all;

  void select(SavedRecipeFilter filter) => state = filter;
}

final savedFilterProvider =
    NotifierProvider<SavedFilterNotifier, SavedRecipeFilter>(
  SavedFilterNotifier.new,
);

class SavedSortNotifier extends Notifier<SavedRecipeSort> {
  @override
  SavedRecipeSort build() => SavedRecipeSort.newest;

  void cycle() {
    final values = SavedRecipeSort.values;
    state = values[(values.indexOf(state) + 1) % values.length];
  }
}

final savedSortProvider = NotifierProvider<SavedSortNotifier, SavedRecipeSort>(
  SavedSortNotifier.new,
);

final filteredSavedRecipesProvider = Provider<AsyncValue<List<Recipe>>>((ref) {
  final savedAsync = ref.watch(savedRecipesStreamProvider);
  final query = ref.watch(savedSearchQueryProvider).trim().toLowerCase();
  final filter = ref.watch(savedFilterProvider);
  final sort = ref.watch(savedSortProvider);

  return savedAsync.whenData((recipes) {
    final filtered = recipes.where((recipe) {
      if (query.isNotEmpty) {
        final matchesQuery = recipe.name.toLowerCase().contains(query) ||
            recipe.description.toLowerCase().contains(query) ||
            recipe.category.toLowerCase().contains(query) ||
            recipe.ingredients.any((i) => i.name.toLowerCase().contains(query));
        if (!matchesQuery) return false;
      }

      switch (filter) {
        case SavedRecipeFilter.all:
          return true;
        case SavedRecipeFilter.quick:
          return recipe.totalTimeMinutes < 30;
        case SavedRecipeFilter.highProtein:
          return recipe.dietaryLabels
              .any((l) => l.toLowerCase().contains('protein'));
        case SavedRecipeFilter.lowCarb:
          return recipe.dietaryLabels
              .any((l) => l.toLowerCase().contains('low carb') || l.toLowerCase().contains('low-carb'));
        case SavedRecipeFilter.vegetarian:
          return recipe.dietaryLabels
              .any((l) => l.toLowerCase().contains('vegetarian'));
        case SavedRecipeFilter.keto:
          return recipe.dietaryLabels
              .any((l) => l.toLowerCase().contains('keto'));
      }
    }).toList();

    switch (sort) {
      case SavedRecipeSort.newest:
        break;
      case SavedRecipeSort.quickest:
        filtered.sort((a, b) => a.totalTimeMinutes.compareTo(b.totalTimeMinutes));
      case SavedRecipeSort.alphabetical:
        filtered.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    return filtered;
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
