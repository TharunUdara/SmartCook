import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_exception.dart';
import '../../../models/recipe.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/recipe_badges.dart';
import '../../../shared/widgets/recipe_image.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../saved/providers/saved_recipes_provider.dart';
import '../providers/recipe_generation_provider.dart';

class RecipeResultsScreen extends ConsumerStatefulWidget {
  const RecipeResultsScreen({super.key});

  @override
  ConsumerState<RecipeResultsScreen> createState() =>
      _RecipeResultsScreenState();
}

class _RecipeResultsScreenState extends ConsumerState<RecipeResultsScreen> {
  int? _targetServings;
  final Set<int> _checkedIngredients = {};
  int _currentStep = 0;

  /// Recipe pending save after the user authenticates.
  /// Set when the user taps Save while signed out, cleared after the save
  /// attempt (success or failure).
  Recipe? _pendingSaveRecipe;

  /// Screen-scoped messenger key so snackbars belong exclusively to
  /// [RecipeResultsScreen] and are naturally removed when the screen pops.
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    // Listen for auth-state changes so we can auto-save after sign-in.
    // We use addPostFrameCallback to ensure the widget is fully mounted before
    // the listener is active.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.listenManual(authStateProvider, (previous, next) {
        final wasSignedOut = previous?.value == null;
        final isNowSignedIn = next.value != null;
        if (wasSignedOut && isNowSignedIn && _pendingSaveRecipe != null) {
          _doSave(_pendingSaveRecipe!);
          _pendingSaveRecipe = null;
        }
      });
    });
  }

  Future<void> _toggleSave(Recipe recipe, bool isSaved) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      // Capture a stable router reference BEFORE showing the SnackBar so the
      // callback is not tied to this widget's BuildContext lifecycle.
      final router = GoRouter.of(context);

      // Store the recipe so we can auto-save it once the user signs in.
      _pendingSaveRecipe = recipe;

      if (!mounted) return;

      final messenger = _scaffoldMessengerKey.currentState;
      if (messenger == null) return;

      // Clear any existing sign-in banner so repeated taps never stack.
      messenger.clearSnackBars();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          persist: false,
          content: const Text('Sign in to save recipes to your cloud library.'),
          action: SnackBarAction(
            label: 'Sign In',
            textColor: AppColors.primary,
            onPressed: () {
              _scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
              router.push('/auth');
            },
          ),
        ),
      );
      return;
    }

    final outcome = await ref
        .read(savedRecipeActionsProvider.notifier)
        .toggleSave(recipe, isCurrentlySaved: isSaved);
    if (!mounted) return;
    _showSaveOutcomeSnackBar(recipe, outcome);
  }

  /// Saves [recipe] for the currently authenticated user and shows a feedback
  /// snackbar. Called automatically after a successful sign-in when a pending
  /// save was stored.
  Future<void> _doSave(Recipe recipe) async {
    final outcome = await ref
        .read(savedRecipeActionsProvider.notifier)
        .toggleSave(recipe, isCurrentlySaved: false);
    if (!mounted) return;
    _showSaveOutcomeSnackBar(recipe, outcome);
  }

  void _showSaveOutcomeSnackBar(Recipe recipe, SaveToggleOutcome outcome) {
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger.clearSnackBars();
    switch (outcome) {
      case SaveToggleOutcome.saved:
        messenger.showSnackBar(
          SnackBar(content: Text('Saved "${recipe.name}" to your library.')),
        );
      case SaveToggleOutcome.alreadySaved:
        messenger.showSnackBar(
          SnackBar(
            content: Text('"${recipe.name}" is already in your saved recipes.'),
          ),
        );
      case SaveToggleOutcome.removed:
        messenger.showSnackBar(
          SnackBar(content: Text('Removed "${recipe.name}" from saved.')),
        );
      case SaveToggleOutcome.failed:
        final err = ref.read(savedRecipeActionsProvider).error;
        final message = err is AppException
            ? err.message
            : (err?.toString() ?? 'Could not save recipe.');
        messenger.showSnackBar(
          SnackBar(content: Text(message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = ref.watch(activeRecipeProvider);
    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Recipe Details')),
        body: EmptyStateView(
          icon: Icons.restaurant_menu_rounded,
          title: 'No recipe selected',
          subtitle: 'Pick a recipe from Home or generate one with AI.',
          actionLabel: 'Back to Home',
          onAction: () => context.go('/home'),
        ),
      );
    }

    final servings = _targetServings ?? recipe.servings;
    final savedRecipes = ref.watch(savedRecipesStreamProvider).value ?? const [];
    final isSaved = savedRecipes.any(
      (r) =>
          r.id == recipe.id ||
          r.name.toLowerCase() == recipe.name.toLowerCase(),
    );
    final totalSteps = recipe.instructions.length;
    final safeStep = totalSteps == 0 ? 0 : _currentStep.clamp(0, totalSteps - 1);
    final progress = totalSteps == 0 ? 0.0 : (safeStep + 1) / totalSteps;

    return ScaffoldMessenger(
      key: _scaffoldMessengerKey,
      child: Scaffold(
        body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: AppColors.background,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: AppColors.background.withValues(alpha: 0.75),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppColors.textPrimary,
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: AppColors.background.withValues(alpha: 0.75),
                  child: IconButton(
                    icon: Icon(
                      isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: isSaved ? AppColors.primary : AppColors.textPrimary,
                    ),
                    tooltip: isSaved ? 'Unsave recipe' : 'Save recipe',
                    onPressed: () => _toggleSave(recipe, isSaved),
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  RecipeImage(
                    imageAsset: recipe.imageAsset,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.background.withValues(alpha: 0.9),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    bottom: 16,
                    child: SourceBadge(isSampleData: recipe.isSampleData),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    recipe.description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (recipe.dietaryLabels.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: recipe.dietaryLabels.map((label) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _StatTile(
                        label: 'Prep',
                        value: '${recipe.preparationTimeMinutes}m',
                      ),
                      const SizedBox(width: 8),
                      _StatTile(
                        label: 'Cook',
                        value: '${recipe.cookingTimeMinutes}m',
                      ),
                      const SizedBox(width: 8),
                      _StatTile(
                        label: 'Total',
                        value: '${recipe.totalTimeMinutes}m',
                      ),
                      const SizedBox(width: 8),
                      _StatTile(
                        label: 'Level',
                        value: recipe.difficulty,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Servings',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                'Quantities scale automatically',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton.outlined(
                                onPressed: servings > 1
                                    ? () => setState(
                                          () => _targetServings = servings - 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.remove_rounded),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  '$servings',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              IconButton.outlined(
                                onPressed: servings < 12
                                    ? () => setState(
                                          () => _targetServings = servings + 1,
                                        )
                                    : null,
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Ingredients (${recipe.ingredients.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recipe.ingredients.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: AppColors.border,
                      ),
                      itemBuilder: (context, index) {
                        final ingredient = recipe.ingredients[index];
                        final checked = _checkedIngredients.contains(index);
                        final qty = ingredient.formattedQuantity(
                          baseServings: recipe.servings,
                          targetServings: servings,
                        );
                        return CheckboxListTile(
                          value: checked,
                          activeColor: AppColors.success,
                          checkColor: Colors.white,
                          controlAffinity: ListTileControlAffinity.leading,
                          onChanged: (value) {
                            setState(() {
                              if (value == true) {
                                _checkedIngredients.add(index);
                              } else {
                                _checkedIngredients.remove(index);
                              }
                            });
                          },
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ingredient.name,
                                  style: TextStyle(
                                    color: checked
                                        ? AppColors.textSecondary
                                        : AppColors.textPrimary,
                                    decoration: checked
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              if (ingredient.isAdditional)
                                Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'Extra',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ),
                              Text(
                                qty,
                                style: const TextStyle(
                                  color: AppColors.secondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Cooking Instructions',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (totalSteps > 0)
                        Text(
                          'Step ${safeStep + 1} of $totalSteps',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (totalSteps > 0) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceVariant,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...List.generate(totalSteps, (index) {
                      final isCurrent = index == safeStep;
                      final isCompleted = index < safeStep;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _currentStep = index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? AppColors.surfaceElevated
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCurrent
                                    ? AppColors.primary
                                    : AppColors.border,
                                width: isCurrent ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: isCompleted
                                      ? AppColors.success
                                      : isCurrent
                                          ? AppColors.primary
                                          : AppColors.surfaceVariant,
                                  child: isCompleted
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          '${index + 1}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isCurrent
                                                ? AppColors.background
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    recipe.instructions[index],
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: isCurrent
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: safeStep > 0
                                ? () => setState(() => _currentStep = safeStep - 1)
                                : null,
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Previous'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: safeStep < totalSteps - 1
                                ? () => setState(() => _currentStep = safeStep + 1)
                                : () => context.go('/home'),
                            icon: Icon(
                              safeStep < totalSteps - 1
                                  ? Icons.arrow_forward_rounded
                                  : Icons.check_circle_outline_rounded,
                            ),
                            label: Text(
                              safeStep < totalSteps - 1
                                  ? 'Next Step'
                                  : 'Finish & Home',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
