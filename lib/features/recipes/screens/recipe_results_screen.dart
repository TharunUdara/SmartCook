import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_exception.dart';
import '../../../models/recipe.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass/glass_icon_button.dart';
import '../../../shared/widgets/recipe_badges.dart';
import '../../../shared/widgets/recipe_image.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../ingredients/providers/ingredient_provider.dart';
import '../../saved/providers/saved_recipes_provider.dart';
import '../providers/recipe_generation_provider.dart';
import 'cooking_mode_screen.dart';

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

  // Inline timer state for the active cooking step
  Timer? _stepTimer;
  int? _timerStepIndex;
  int _timerSecondsLeft = 0;
  bool _timerRunning = false;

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

  @override
  void dispose() {
    _stepTimer?.cancel();
    super.dispose();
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
        final message = userFacingErrorMessage(
          err,
          fallback: 'Could not save recipe. Please try again.',
        );
        messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _shareRecipe(Recipe recipe, int servings) async {
    final ingredientsText = recipe.ingredients
        .map(
          (i) =>
              '• ${i.formattedQuantity(baseServings: recipe.servings, targetServings: servings)} ${i.name}',
        )
        .join('\n');
    final summary =
        '${recipe.name} (${recipe.totalTimeMinutes} min • $servings servings)\n\n'
        '${recipe.description}\n\nIngredients:\n$ingredientsText';

    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    final messenger = _scaffoldMessengerKey.currentState;
    messenger?.clearSnackBars();
    messenger?.showSnackBar(
      const SnackBar(content: Text('Recipe copied to clipboard.')),
    );
  }

  void _toggleInlineTimer(int stepIndex, int minutes) {
    if (_timerStepIndex == stepIndex && _timerRunning) {
      _stepTimer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }

    _stepTimer?.cancel();
    if (_timerStepIndex != stepIndex || _timerSecondsLeft <= 0) {
      _timerStepIndex = stepIndex;
      _timerSecondsLeft = minutes * 60;
    }

    setState(() => _timerRunning = true);
    _stepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_timerSecondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _timerSecondsLeft = 0;
          _timerRunning = false;
        });
        _scaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('Step ${stepIndex + 1} timer finished!')),
        );
      } else {
        setState(() => _timerSecondsLeft -= 1);
      }
    });
  }

  String _formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _launchCookingMode(Recipe recipe, int initialStep) async {
    final returnedStep = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) =>
            CookingModeScreen(recipe: recipe, initialStep: initialStep),
      ),
    );
    if (!mounted || returnedStep == null) return;
    setState(() => _currentStep = returnedStep);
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
    final savedRecipes =
        ref.watch(savedRecipesStreamProvider).value ?? const [];
    final isSaved = savedRecipes.any(
      (r) =>
          r.id == recipe.id ||
          r.name.toLowerCase() == recipe.name.toLowerCase(),
    );

    final pantryItems = ref.watch(ingredientInputProvider).ingredients;
    final pantryLower = pantryItems.map((e) => e.toLowerCase()).toSet();
    final hasPantryContext = pantryLower.isNotEmpty;

    int inPantryCount = 0;
    final ingredientInPantry = recipe.ingredients.map((ing) {
      if (hasPantryContext) {
        final ingLower = ing.name.toLowerCase();
        final matched = pantryLower.any(
          (p) => ingLower.contains(p) || p.contains(ingLower),
        );
        if (matched) inPantryCount++;
        return matched;
      }
      if (!ing.isAdditional) {
        inPantryCount++;
        return true;
      }
      return false;
    }).toList();

    final neededCount = recipe.ingredients.length - inPantryCount;
    final allChecked =
        recipe.ingredients.isNotEmpty &&
        _checkedIngredients.length == recipe.ingredients.length;

    final totalSteps = recipe.instructions.length;
    final safeStep = totalSteps == 0
        ? 0
        : _currentStep.clamp(0, totalSteps - 1);
    final progress = totalSteps == 0 ? 0.0 : (safeStep + 1) / totalSteps;

    return ScaffoldMessenger(
      key: _scaffoldMessengerKey,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: AppColors.background,
              leading: Padding(
                padding: const EdgeInsets.all(6),
                child: GlassIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => context.pop(),
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: GlassIconButton(
                    icon: Icons.share_rounded,
                    tooltip: 'Share recipe',
                    onPressed: () => _shareRecipe(recipe, servings),
                  ),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 6, 12, 6),
                  child: GlassIconButton(
                    icon: isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    isActive: isSaved,
                    tooltip: isSaved ? 'Unsave recipe' : 'Save recipe',
                    onPressed: () => _toggleSave(recipe, isSaved),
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
                            Colors.black.withValues(alpha: 0.35),
                            Colors.transparent,
                            AppColors.background.withValues(alpha: 0.94),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 16,
                      child: Row(
                        children: [
                          if (hasPantryContext)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.background.withValues(
                                  alpha: 0.8,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 13,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '$inPantryCount/${recipe.ingredients.length} Pantry Match',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            SourceBadge(isSampleData: recipe.isSampleData),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(
                                alpha: 0.8,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              recipe.category,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      style: Theme.of(context).textTheme.headlineLarge,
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
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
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
                    const SizedBox(height: 12),
                    Text(
                      recipe.description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 20),

                    // 4-tile metadata row
                    Row(
                      children: [
                        _StatTile(
                          icon: Icons.restaurant_rounded,
                          label: 'PREP',
                          value: '${recipe.preparationTimeMinutes}m',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          icon: Icons.local_fire_department_rounded,
                          label: 'COOK',
                          value: '${recipe.cookingTimeMinutes}m',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          icon: Icons.schedule_rounded,
                          label: 'TOTAL',
                          value: '${recipe.totalTimeMinutes}m',
                        ),
                        const SizedBox(width: 8),
                        _StatTile(
                          icon: Icons.verified_rounded,
                          label: 'LEVEL',
                          value: recipe.difficulty,
                          accentColor: AppColors.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Servings stepper
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Servings',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(
                                  'Quantities recalculate in real-time',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: servings > 1
                                ? () => setState(
                                    () => _targetServings = servings - 1,
                                  )
                                : null,
                            icon: const Icon(Icons.remove_rounded, size: 18),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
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
                            icon: const Icon(Icons.add_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Ingredients header + Check all
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ingredients (${recipe.ingredients.length})',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasPantryContext
                                  ? '$inPantryCount from your pantry • $neededCount extra needed'
                                  : '$inPantryCount core • $neededCount optional extras',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              if (allChecked) {
                                _checkedIngredients.clear();
                              } else {
                                _checkedIngredients.addAll(
                                  List.generate(
                                    recipe.ingredients.length,
                                    (i) => i,
                                  ),
                                );
                              }
                            });
                          },
                          child: Text(
                            allChecked ? 'Uncheck all' : 'Check all',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Ingredients checklist
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: recipe.ingredients.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final ingredient = recipe.ingredients[index];
                          final checked = _checkedIngredients.contains(index);
                          final isInPantry = ingredientInPantry[index];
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
                                    '$qty ${ingredient.name}'.trim(),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: checked
                                          ? AppColors.textSecondary
                                          : AppColors.textPrimary,
                                      decoration: checked
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isInPantry
                                        ? AppColors.success.withValues(
                                            alpha: 0.14,
                                          )
                                        : AppColors.primary.withValues(
                                            alpha: 0.14,
                                          ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    isInPantry ? 'In Pantry' : '+ Needed',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isInPantry
                                          ? AppColors.success
                                          : AppColors.secondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Cooking instructions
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
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: AppColors.surfaceVariant,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...List.generate(totalSteps, (index) {
                        final isCurrent = index == safeStep;
                        final isCompleted = index < safeStep;
                        final stepText = recipe.instructions[index];
                        final detectedMins = extractStepMinutes(stepText);
                        final isTimerActiveForStep =
                            _timerStepIndex == index &&
                            (_timerRunning || _timerSecondsLeft > 0);

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => setState(() => _currentStep = index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? AppColors.surfaceElevated
                                    : AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isCurrent
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: isCurrent ? 1.5 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 13,
                                        backgroundColor: isCompleted
                                            ? AppColors.success
                                            : isCurrent
                                            ? AppColors.primary
                                            : AppColors.surfaceVariant,
                                        child: isCompleted
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 15,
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
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          isCompleted
                                              ? 'STEP ${index + 1} • COMPLETED'
                                              : isCurrent
                                              ? 'STEP ${index + 1} • CURRENT'
                                              : 'STEP ${index + 1} • UPCOMING',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                            color: isCompleted
                                                ? AppColors.success
                                                : isCurrent
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (detectedMins != null)
                                        Text(
                                          '~$detectedMins min',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.secondary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    stepText,
                                    maxLines: isCurrent ? null : 2,
                                    overflow: isCurrent
                                        ? null
                                        : TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyLarge
                                        ?.copyWith(
                                          color: isCurrent
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                  ),
                                  if (isCurrent) ...[
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: () => _toggleInlineTimer(
                                        index,
                                        detectedMins ?? 5,
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 40),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        side: BorderSide(
                                          color: isTimerActiveForStep
                                              ? AppColors.primary
                                              : AppColors.border,
                                        ),
                                      ),
                                      icon: Icon(
                                        _timerStepIndex == index &&
                                                _timerRunning
                                            ? Icons.pause_rounded
                                            : Icons.timer_outlined,
                                        size: 17,
                                        color: AppColors.primary,
                                      ),
                                      label: Text(
                                        _timerStepIndex == index &&
                                                _timerSecondsLeft > 0
                                            ? '${_timerRunning ? "Pause" : "Resume"} ${_formatTimer(_timerSecondsLeft)}'
                                            : 'Start ${detectedMins ?? 5}:00 Timer',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ),
                                  ],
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
                                  ? () => setState(
                                      () => _currentStep = safeStep - 1,
                                    )
                                  : null,
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              icon: const Icon(Icons.arrow_back_rounded),
                              label: const Text('Previous'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: safeStep < totalSteps - 1
                                  ? () => setState(
                                      () => _currentStep = safeStep + 1,
                                    )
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
                      const SizedBox(height: 18),

                      // Launch Dedicated Cooking Mode card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.16,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.primary,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cooking Mode',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Large high-contrast view & step timers',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton(
                              onPressed: () =>
                                  _launchCookingMode(recipe, safeStep),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 42),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                              ),
                              child: const Text('Launch'),
                            ),
                          ],
                        ),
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
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    this.accentColor = AppColors.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 17, color: accentColor),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
