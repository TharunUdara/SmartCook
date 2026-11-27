import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../models/recipe.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../recipes/providers/recipe_generation_provider.dart';
import '../../saved/providers/saved_recipes_provider.dart';
import '../providers/home_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openRecipe(Recipe recipe) {
    ref.read(activeRecipeProvider.notifier).setRecipe(recipe);
    context.push('/recipe');
  }

  Future<void> _toggleSave(Recipe recipe, bool isSaved) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Sign in to save recipes to your library.'),
          action: SnackBarAction(
            label: 'Sign In',
            textColor: AppColors.primary,
            onPressed: () => context.push('/auth'),
          ),
        ),
      );
      return;
    }

    final outcome = await ref
        .read(savedRecipeActionsProvider.notifier)
        .toggleSave(recipe, isCurrentlySaved: isSaved);
    if (!mounted) return;
    switch (outcome) {
      case SaveToggleOutcome.saved:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${recipe.name}" to your library.')),
        );
      case SaveToggleOutcome.alreadySaved:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${recipe.name}" is already in your saved recipes.'),
          ),
        );
      case SaveToggleOutcome.removed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Removed "${recipe.name}" from saved.')),
        );
      case SaveToggleOutcome.failed:
        final err = ref.read(savedRecipeActionsProvider).error;
        final message = err is AppException
            ? err.message
            : (err?.toString() ?? 'Could not update saved recipe.');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final searchQuery = ref.watch(homeSearchQueryProvider);
    final featuredRecipes = ref.watch(featuredRecipesProvider);
    final popularRecipes = ref.watch(filteredRecipesProvider);
    final savedRecipes = ref.watch(savedRecipesStreamProvider).value ?? const [];
    final savedIds = savedRecipes.map((r) => r.id).toSet();
    final savedNames = savedRecipes.map((r) => r.name.toLowerCase()).toSet();
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.restaurant_rounded,
                            color: AppColors.primary,
                            size: 22,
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
                          tooltip: currentUser == null
                              ? 'Sign in'
                              : 'Account settings',
                          icon: CircleAvatar(
                            radius: 18,
                            backgroundColor: AppColors.surfaceElevated,
                            child: Icon(
                              currentUser == null
                                  ? Icons.person_outline_rounded
                                  : Icons.person_rounded,
                              color: currentUser == null
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (!FirebaseService.isInitialized &&
                        FirebaseService.initializationError != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              color: AppColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                FirebaseService.initializationError!,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    Text(
                      currentUser?.displayName?.isNotEmpty == true
                          ? 'Hi ${currentUser!.displayName}, what are we cooking?'
                          : 'What are we cooking today?',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Discover curated dishes or generate a custom meal with AI.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => ref
                          .read(homeSearchQueryProvider.notifier)
                          .setQuery(value),
                      decoration: InputDecoration(
                        hintText: 'Search recipes by name...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppColors.textSecondary,
                        ),
                        suffixIcon: searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  ref
                                      .read(homeSearchQueryProvider.notifier)
                                      .clear();
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConstants.foodCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = AppConstants.foodCategories[index];
                    final isSelected = category == selectedCategory;
                    return ChoiceChip(
                      label: Text(category),
                      selected: isSelected,
                      showCheckmark: false,
                      onSelected: (_) => ref
                          .read(selectedCategoryProvider.notifier)
                          .select(category),
                    );
                  },
                ),
              ),
            ),
            if (featuredRecipes.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Featured Recipes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton.icon(
                        onPressed: () => context.go('/generate'),
                        icon: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'AI Chef',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 274,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: featuredRecipes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      final recipe = featuredRecipes[index];
                      final isSaved = savedIds.contains(recipe.id) ||
                          savedNames.contains(recipe.name.toLowerCase());
                      return FeaturedRecipeCard(
                        recipe: recipe,
                        isSaved: isSaved,
                        onTap: () => _openRecipe(recipe),
                        onToggleSave: () => _toggleSave(recipe, isSaved),
                      );
                    },
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Popular Recipes',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${popularRecipes.length} dishes',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            if (popularRecipes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No matching recipes',
                  subtitle:
                      'Try a different search term or generate a custom recipe with AI.',
                  actionLabel: 'Generate with AI',
                  onAction: () => context.go('/generate'),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList.separated(
                  itemCount: popularRecipes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final recipe = popularRecipes[index];
                    return CompactRecipeCard(
                      recipe: recipe,
                      onTap: () => _openRecipe(recipe),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
