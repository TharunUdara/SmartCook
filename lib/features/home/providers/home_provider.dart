import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/sample_recipes.dart';
import '../../../models/recipe.dart';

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
  final query = ref.watch(homeSearchQueryProvider).trim().toLowerCase();

  return SampleRecipes.all.where((recipe) {
    if (!recipe.isFeatured) return false;
    final matchesCategory = category == 'All' || recipe.category == category;
    final matchesQuery = query.isEmpty ||
        recipe.name.toLowerCase().contains(query) ||
        recipe.description.toLowerCase().contains(query);
    return matchesCategory && matchesQuery;
  }).toList();
});

final filteredRecipesProvider = Provider<List<Recipe>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(homeSearchQueryProvider).trim().toLowerCase();

  return SampleRecipes.all.where((recipe) {
    final matchesCategory = category == 'All' || recipe.category == category;
    final matchesQuery = query.isEmpty ||
        recipe.name.toLowerCase().contains(query) ||
        recipe.description.toLowerCase().contains(query) ||
        recipe.ingredients
            .any((ing) => ing.name.toLowerCase().contains(query));
    return matchesCategory && matchesQuery;
  }).toList();
});
