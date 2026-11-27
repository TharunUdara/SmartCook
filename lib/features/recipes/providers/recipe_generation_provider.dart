import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/recipe.dart';
import '../../../services/gemini_service.dart';

final geminiServiceProvider = Provider<GeminiService>((ref) {
  return GeminiService();
});

class ActiveRecipeNotifier extends Notifier<Recipe?> {
  @override
  Recipe? build() => null;

  void setRecipe(Recipe recipe) => state = recipe;

  void clear() => state = null;
}

final activeRecipeProvider = NotifierProvider<ActiveRecipeNotifier, Recipe?>(
  ActiveRecipeNotifier.new,
);

class RecipeGenerationNotifier extends Notifier<AsyncValue<Recipe?>> {
  @override
  AsyncValue<Recipe?> build() => const AsyncData(null);

  Future<Recipe?> generate({
    required List<String> ingredients,
    required int servings,
    String dietaryPreference = 'None',
    List<String> excludedIngredients = const [],
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final recipe = await ref.read(geminiServiceProvider).generateRecipe(
            ingredients: ingredients,
            servings: servings,
            dietaryPreference: dietaryPreference,
            excludedIngredients: excludedIngredients,
          );
      ref.read(activeRecipeProvider.notifier).setRecipe(recipe);
      return recipe;
    });
    state = result;
    return result.value;
  }

  void reset() {
    state = const AsyncData(null);
  }
}

final recipeGenerationProvider =
    NotifierProvider<RecipeGenerationNotifier, AsyncValue<Recipe?>>(
  RecipeGenerationNotifier.new,
);
