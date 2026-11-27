import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../recipes/providers/recipe_generation_provider.dart';
import '../providers/ingredient_provider.dart';

class IngredientInputScreen extends ConsumerStatefulWidget {
  const IngredientInputScreen({super.key});

  @override
  ConsumerState<IngredientInputScreen> createState() =>
      _IngredientInputScreenState();
}

class _IngredientInputScreenState extends ConsumerState<IngredientInputScreen> {
  final _ingredientController = TextEditingController();
  final _excludedController = TextEditingController();

  @override
  void dispose() {
    _ingredientController.dispose();
    _excludedController.dispose();
    super.dispose();
  }

  void _addIngredient() {
    final added = ref
        .read(ingredientInputProvider.notifier)
        .addIngredient(_ingredientController.text);
    if (added) {
      _ingredientController.clear();
    }
  }

  void _addExcluded() {
    final added = ref
        .read(ingredientInputProvider.notifier)
        .addExcludedIngredient(_excludedController.text);
    if (added) {
      _excludedController.clear();
    }
  }

  Future<void> _generateRecipe() async {
    final inputState = ref.read(ingredientInputProvider);
    if (inputState.ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one ingredient to generate a recipe.'),
        ),
      );
      return;
    }

    final recipe = await ref.read(recipeGenerationProvider.notifier).generate(
          ingredients: inputState.ingredients,
          servings: inputState.servings,
          dietaryPreference: inputState.dietaryPreference,
          excludedIngredients: inputState.excludedIngredients,
        );

    if (!mounted) return;
    if (recipe != null) {
      context.push('/recipe');
    }
  }

  @override
  Widget build(BuildContext context) {
    final inputState = ref.watch(ingredientInputProvider);
    final generationState = ref.watch(recipeGenerationProvider);
    final isLoading = generationState.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Recipe Generator'),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What ingredients do you have?',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add items from your kitchen and SmartCook will craft a tailored recipe.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ingredientController,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => ref
                              .read(ingredientInputProvider.notifier)
                              .clearError(),
                          onSubmitted: (_) => _addIngredient(),
                          decoration: InputDecoration(
                            hintText: 'e.g. Chicken breast, garlic...',
                            errorText: inputState.validationError,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _addIngredient,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(76, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          child: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                  if (inputState.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Your Ingredients (${inputState.ingredients.length})',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TextButton(
                          onPressed: () => ref
                              .read(ingredientInputProvider.notifier)
                              .clearIngredients(),
                          child: const Text(
                            'Clear all',
                            style: TextStyle(color: AppColors.secondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: inputState.ingredients.map((item) {
                        return InputChip(
                          label: Text(
                            item,
                            style: const TextStyle(color: AppColors.textPrimary),
                          ),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.16),
                          side: const BorderSide(color: AppColors.primary),
                          deleteIconColor: AppColors.primary,
                          onDeleted: () => ref
                              .read(ingredientInputProvider.notifier)
                              .removeIngredient(item),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Text(
                    'Suggested Ingredients',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppConstants.suggestedIngredients.map((item) {
                      final alreadyAdded = inputState.ingredients.any(
                        (e) => e.toLowerCase() == item.toLowerCase(),
                      );
                      return ActionChip(
                        avatar: Icon(
                          alreadyAdded ? Icons.check_rounded : Icons.add_rounded,
                          size: 16,
                          color: alreadyAdded
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        label: Text(
                          item,
                          style: TextStyle(
                            color: alreadyAdded
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                        onPressed: alreadyAdded
                            ? null
                            : () => ref
                                .read(ingredientInputProvider.notifier)
                                .addIngredient(item),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preferences',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Servings',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              Row(
                                children: [
                                  IconButton.outlined(
                                    onPressed: () => ref
                                        .read(ingredientInputProvider.notifier)
                                        .decrementServings(),
                                    icon: const Icon(Icons.remove_rounded),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Text(
                                      '${inputState.servings}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                  ),
                                  IconButton.outlined(
                                    onPressed: () => ref
                                        .read(ingredientInputProvider.notifier)
                                        .incrementServings(),
                                    icon: const Icon(Icons.add_rounded),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Dietary Preference (Optional)',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children:
                                AppConstants.dietaryPreferences.map((pref) {
                              final selected =
                                  inputState.dietaryPreference == pref;
                              return ChoiceChip(
                                label: Text(pref),
                                selected: selected,
                                showCheckmark: false,
                                onSelected: (_) => ref
                                    .read(ingredientInputProvider.notifier)
                                    .setDietaryPreference(pref),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Exclude Ingredients (Optional)',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _excludedController,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _addExcluded(),
                                  decoration: const InputDecoration(
                                    hintText: 'e.g. Peanuts, dairy...',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: _addExcluded,
                                child: const Text('Exclude'),
                              ),
                            ],
                          ),
                          if (inputState.excludedIngredients.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  inputState.excludedIngredients.map((item) {
                                return InputChip(
                                  label: Text(item),
                                  deleteIconColor: AppColors.error,
                                  onDeleted: () => ref
                                      .read(ingredientInputProvider.notifier)
                                      .removeExcludedIngredient(item),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (generationState.hasError) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            color: AppColors.error,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              generationState.error is AppException
                                  ? (generationState.error as AppException)
                                      .message
                                  : generationState.error.toString(),
                              style: const TextStyle(color: AppColors.textPrimary),
                            ),
                          ),
                          TextButton(
                            onPressed: _generateRecipe,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : _generateRecipe,
                icon: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.background,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  isLoading ? 'Crafting your recipe...' : 'Generate Recipe',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
