import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/validators.dart';

class IngredientInputState {
  const IngredientInputState({
    this.ingredients = const [],
    this.servings = 2,
    this.dietaryPreference = 'None',
    this.excludedIngredients = const [],
    this.validationError,
  });

  final List<String> ingredients;
  final int servings;
  final String dietaryPreference;
  final List<String> excludedIngredients;
  final String? validationError;

  IngredientInputState copyWith({
    List<String>? ingredients,
    int? servings,
    String? dietaryPreference,
    List<String>? excludedIngredients,
    String? validationError,
    bool clearError = false,
  }) {
    return IngredientInputState(
      ingredients: ingredients ?? this.ingredients,
      servings: servings ?? this.servings,
      dietaryPreference: dietaryPreference ?? this.dietaryPreference,
      excludedIngredients: excludedIngredients ?? this.excludedIngredients,
      validationError:
          clearError ? null : (validationError ?? this.validationError),
    );
  }
}

class IngredientInputNotifier extends Notifier<IngredientInputState> {
  @override
  IngredientInputState build() => const IngredientInputState();

  /// Validates and adds an ingredient. Returns `true` if added.
  bool addIngredient(String raw) {
    final error = Validators.validateIngredient(
      raw,
      existingIngredients: state.ingredients,
    );
    if (error != null) {
      state = state.copyWith(validationError: error);
      return false;
    }

    final normalized = Validators.normalizeIngredient(raw);
    state = state.copyWith(
      ingredients: [...state.ingredients, normalized],
      clearError: true,
    );
    return true;
  }

  void removeIngredient(String ingredient) {
    state = state.copyWith(
      ingredients: state.ingredients
          .where((item) => item.toLowerCase() != ingredient.toLowerCase())
          .toList(),
      clearError: true,
    );
  }

  void clearIngredients() {
    state = state.copyWith(ingredients: const [], clearError: true);
  }

  void incrementServings() {
    if (state.servings < 12) {
      state = state.copyWith(servings: state.servings + 1);
    }
  }

  void decrementServings() {
    if (state.servings > 1) {
      state = state.copyWith(servings: state.servings - 1);
    }
  }

  void setDietaryPreference(String preference) {
    state = state.copyWith(dietaryPreference: preference);
  }

  bool addExcludedIngredient(String raw) {
    final error = Validators.validateIngredient(
      raw,
      existingIngredients: state.excludedIngredients,
    );
    if (error != null) return false;
    final normalized = Validators.normalizeIngredient(raw);
    state = state.copyWith(
      excludedIngredients: [...state.excludedIngredients, normalized],
    );
    return true;
  }

  void removeExcludedIngredient(String ingredient) {
    state = state.copyWith(
      excludedIngredients: state.excludedIngredients
          .where((item) => item.toLowerCase() != ingredient.toLowerCase())
          .toList(),
    );
  }

  void clearError() {
    if (state.validationError != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final ingredientInputProvider =
    NotifierProvider<IngredientInputNotifier, IngredientInputState>(
  IngredientInputNotifier.new,
);
