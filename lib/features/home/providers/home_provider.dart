import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/sample_recipes.dart';
import '../../../models/recipe.dart';
import '../../saved/providers/saved_recipes_provider.dart';

/// Case-insensitive partial match across title, description, ingredients,
/// category/cuisine, and dietary/tag labels.
bool matchesRecipeQuery(Recipe recipe, String rawQuery) {
  final query = rawQuery.trim().toLowerCase();
  if (query.isEmpty) return true;

  if (recipe.name.toLowerCase().contains(query)) return true;
  if (recipe.description.toLowerCase().contains(query)) return true;
  if (recipe.category.toLowerCase().contains(query)) return true;
  if (recipe.dietaryLabels.any((tag) => tag.toLowerCase().contains(query))) {
    return true;
  }
  if (recipe.ingredients.any((ing) => ing.name.toLowerCase().contains(query))) {
    return true;
  }
  return false;
}

/// Removes duplicate recipes by [Recipe.id] while preserving order.
List<Recipe> deduplicateRecipesById(Iterable<Recipe> recipes) {
  final seenIds = <String>{};
  final result = <Recipe>[];
  for (final recipe in recipes) {
    if (seenIds.add(recipe.id)) {
      result.add(recipe);
    }
  }
  return result;
}

class SelectedCategoryNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  void select(String category) => state = category;
}

final selectedCategoryProvider =
    NotifierProvider<SelectedCategoryNotifier, String>(
  SelectedCategoryNotifier.new,
);

class HomeSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final homeSearchQueryProvider =
    NotifierProvider<HomeSearchQueryNotifier, String>(
  HomeSearchQueryNotifier.new,
);

final featuredRecipesProvider = Provider<List<Recipe>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(homeSearchQueryProvider);

  return deduplicateRecipesById(
    SampleRecipes.all.where((recipe) {
      if (!recipe.isFeatured) return false;
      final matchesCategory = category == 'All' || recipe.category == category;
      return matchesCategory && matchesRecipeQuery(recipe, query);
    }),
  );
});

final filteredRecipesProvider = Provider<List<Recipe>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(homeSearchQueryProvider);

  return deduplicateRecipesById(
    SampleRecipes.all.where((recipe) {
      final matchesCategory = category == 'All' || recipe.category == category;
      return matchesCategory && matchesRecipeQuery(recipe, query);
    }),
  );
});

/// Filters the signed-in user's already-loaded Firestore saved recipes locally
/// so typing in the Home search bar never triggers extra Firestore queries.
final savedHomeSearchResultsProvider = Provider<AsyncValue<List<Recipe>>>((ref) {
  final savedAsync = ref.watch(savedRecipesStreamProvider);
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(homeSearchQueryProvider);

  return savedAsync.whenData((recipes) {
    return deduplicateRecipesById(
      recipes.where((recipe) {
        final matchesCategory = category == 'All' ||
            recipe.category.toLowerCase() == category.toLowerCase();
        return matchesCategory && matchesRecipeQuery(recipe, query);
      }),
    );
  });
});
