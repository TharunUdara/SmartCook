import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/glass/glass_filter_chip.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../authentication/providers/auth_provider.dart';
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
  bool _generatePressed = false;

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
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top brand header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, Color(0xFFFF6D1F)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.restaurant_rounded,
                      color: AppColors.background,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    AppConstants.appName,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => context.push('/auth'),
                    tooltip: currentUser == null ? 'Sign in' : 'Account settings',
                    icon: currentUser == null
                        ? const CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.surfaceElevated,
                            child: Icon(
                              Icons.person_outline_rounded,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          )
                        : ProfileAvatar(
                            avatarId: ref.watch(selectedAvatarIdProvider),
                            radius: 18,
                            showBorder: true,
                            borderColor: AppColors.primary,
                            borderWidth: 1.5,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // AI Smart Pantry pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'AI Smart Pantry',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Text(
                'What ingredients do you have?',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Add ingredients from your pantry and let AI craft a recipe tailored to your taste.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),

              // Ingredient input + Add button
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
                        hintText: 'e.g., Chicken breast, bell pepper...',
                        errorText: inputState.validationError,
                        prefixIcon: const Icon(
                          Icons.egg_alt_outlined,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : _addIngredient,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(86, 52),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // In Your Pantry section
              Row(
                children: [
                  Text(
                    'In Your Pantry',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${inputState.ingredients.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (inputState.ingredients.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => ref
                          .read(ingredientInputProvider.notifier)
                          .clearIngredients(),
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      label: const Text(
                        'Clear all',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (inputState.ingredients.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    'Your pantry is empty. Add ingredients above or tap suggestions below.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: inputState.ingredients.map((item) {
                    return Container(
                      padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => ref
                                .read(ingredientInputProvider.notifier)
                                .removeIngredient(item),
                            child: const Padding(
                              padding: EdgeInsets.all(2),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 22),

              // Suggested Additions
              Row(
                children: [
                  const Icon(
                    Icons.thumb_up_alt_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Suggested Additions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '• Pairs well',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.suggestedIngredients.map((item) {
                  final alreadyAdded = inputState.ingredients.any(
                    (e) => e.toLowerCase() == item.toLowerCase(),
                  );
                  return GlassFilterChip(
                    label: item,
                    selected: alreadyAdded,
                    filledOrangeWhenSelected: false,
                    icon: alreadyAdded ? Icons.check_rounded : Icons.add_rounded,
                    onTap: alreadyAdded
                        ? () {}
                        : () => ref
                            .read(ingredientInputProvider.notifier)
                            .addIngredient(item),
                  );
                }).toList(),
              ),

              const SizedBox(height: 24),

              // Recipe Preferences surface
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Recipe Preferences',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'Customize portions & dietary balance',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Target Servings stepper box
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Target Servings',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Scales ingredient ratios',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: inputState.servings > 1
                                ? () => ref
                                    .read(ingredientInputProvider.notifier)
                                    .decrementServings()
                                : null,
                            icon: const Icon(Icons.remove_rounded, size: 18),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Column(
                              children: [
                                Text(
                                  '${inputState.servings}',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  'Servings',
                                  style: TextStyle(
                                    color: AppColors.secondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: inputState.servings < 12
                                ? () => ref
                                    .read(ingredientInputProvider.notifier)
                                    .incrementServings()
                                : null,
                            icon: const Icon(Icons.add_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    Text(
                      'Dietary Goals',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppConstants.dietaryPreferences.map((pref) {
                        final selected = inputState.dietaryPreference == pref;
                        return GlassFilterChip(
                          label: pref,
                          selected: selected,
                          onTap: () => ref
                              .read(ingredientInputProvider.notifier)
                              .setDietaryPreference(pref),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Exclude Ingredients',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          'Allergies & dislikes',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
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
                              hintText: 'e.g., Peanuts, Dairy, Shellfish...',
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
                        children: inputState.excludedIngredients.map((item) {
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
                              ? (generationState.error as AppException).message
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

              const SizedBox(height: 22),

              // Warm orange gradient Generate button
              GestureDetector(
                onTapDown: isLoading
                    ? null
                    : (_) => setState(() => _generatePressed = true),
                onTapUp: (_) => setState(() => _generatePressed = false),
                onTapCancel: () => setState(() => _generatePressed = false),
                child: AnimatedScale(
                  scale: _generatePressed ? 0.98 : 1.0,
                  duration: const Duration(milliseconds: 110),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isLoading
                            ? [
                                AppColors.primary.withValues(alpha: 0.6),
                                const Color(0xFFFF6D1F).withValues(alpha: 0.6),
                              ]
                            : const [AppColors.primary, Color(0xFFFF6D1F)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.30),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: isLoading ? null : _generateRecipe,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        minimumSize: const Size(double.infinity, 54),
                      ),
                      icon: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppColors.background,
                              ),
                            )
                          : const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.background,
                            ),
                      label: Text(
                        isLoading ? 'Crafting your recipe...' : 'Generate Recipe',
                        style: const TextStyle(
                          color: AppColors.background,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.circle, size: 7, color: AppColors.success),
                  SizedBox(width: 6),
                  Text(
                    'Powered by SmartCook AI',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
