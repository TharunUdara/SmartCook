import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../models/recipe.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/glass/glass_filter_chip.dart';
import '../../../shared/widgets/glass/glass_search_bar.dart';
import '../../../shared/widgets/loading/recipe_card_skeleton.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../ingredients/providers/ingredient_provider.dart';
import '../../recipes/providers/recipe_generation_provider.dart';
import '../providers/saved_recipes_provider.dart';

class SavedRecipesScreen extends ConsumerStatefulWidget {
  const SavedRecipesScreen({super.key});

  @override
  ConsumerState<SavedRecipesScreen> createState() => _SavedRecipesScreenState();
}

class _SavedRecipesScreenState extends ConsumerState<SavedRecipesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> _findPantryMatches(
    List<Recipe> savedRecipes,
    List<String> pantryItems,
  ) {
    if (pantryItems.isEmpty || savedRecipes.isEmpty) return const [];
    final pantryLower = pantryItems.map((e) => e.toLowerCase()).toSet();
    return savedRecipes.where((recipe) {
      return recipe.ingredients.any((ing) {
        final ingLower = ing.name.toLowerCase();
        return pantryLower.any((p) => ingLower.contains(p) || p.contains(ingLower));
      });
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateProvider);
    final user = authAsync.value;
    final rawSavedAsync = ref.watch(savedRecipesStreamProvider);
    final savedAsync = ref.watch(filteredSavedRecipesProvider);
    final searchQuery = ref.watch(savedSearchQueryProvider);
    final activeFilter = ref.watch(savedFilterProvider);
    final activeSort = ref.watch(savedSortProvider);
    final pantryItems = ref.watch(ingredientInputProvider).ingredients;

    final totalSavedCount = rawSavedAsync.value?.length ?? 0;
    final pantryMatches = _findPantryMatches(
      rawSavedAsync.value ?? const [],
      pantryItems,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top brand bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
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
                  if (user == null)
                    Text(
                      'Saved Recipes',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  if (user == null) const Spacer(),
                  IconButton(
                    onPressed: () => context.push('/auth'),
                    tooltip: user == null ? 'Sign in' : 'Account settings',
                    icon: user == null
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
            ),

            if (user == null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 100),
                  child: EmptyStateView(
                    icon: Icons.lock_outline_rounded,
                    title: 'Sign in to sync recipes',
                    subtitle:
                        'Create an account or continue as a guest to save recipes across sessions.',
                    actionLabel: 'Sign In',
                    onAction: () => context.push('/auth'),
                  ),
                ),
              )
            else ...[
              // Title + Count + Real Cloud Sync Status + Sort
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Saved Recipes',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$totalSavedCount',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _CloudSyncBadge(savedAsync: rawSavedAsync),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(savedSortProvider.notifier).cycle(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.sort_rounded, size: 16),
                      label: Text(
                        activeSort.label,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

              // Glass Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: GlassSearchBar(
                  controller: _searchController,
                  hintText: 'Search saved recipes...',
                  onChanged: (value) => ref
                      .read(savedSearchQueryProvider.notifier)
                      .setQuery(value),
                  onClear: () {
                    _searchController.clear();
                    ref.read(savedSearchQueryProvider.notifier).clear();
                  },
                ),
              ),

              // Filter Chips
              SizedBox(
                height: 38,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: SavedRecipeFilter.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = SavedRecipeFilter.values[index];
                    return GlassFilterChip(
                      label: filter == SavedRecipeFilter.all
                          ? 'All ($totalSavedCount)'
                          : filter.label,
                      selected: activeFilter == filter,
                      onTap: () =>
                          ref.read(savedFilterProvider.notifier).select(filter),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Grid + Pantry Match Card
              Expanded(
                child: savedAsync.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: 4,
                      itemBuilder: (_, _) => const RecipeCardSkeleton(
                        height: 200,
                        borderRadius: 16,
                      ),
                    ),
                  ),
                  error: (error, _) => ErrorStateView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(savedRecipesStreamProvider),
                  ),
                  data: (recipes) {
                    if (recipes.isEmpty) {
                      final hasFilters = searchQuery.isNotEmpty ||
                          activeFilter != SavedRecipeFilter.all;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 100),
                        child: EmptyStateView(
                          icon: Icons.bookmark_border_rounded,
                          title: hasFilters
                              ? 'No matching saved recipes'
                              : 'No saved recipes yet',
                          subtitle: hasFilters
                              ? 'Try clearing your search or filter.'
                              : 'Generate a recipe with AI or bookmark a featured dish.',
                          actionLabel:
                              hasFilters ? 'Reset Filters' : 'Generate Recipe',
                          onAction: hasFilters
                              ? () {
                                  _searchController.clear();
                                  ref
                                      .read(savedSearchQueryProvider.notifier)
                                      .clear();
                                  ref
                                      .read(savedFilterProvider.notifier)
                                      .select(SavedRecipeFilter.all);
                                }
                              : () => context.go('/generate'),
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount = constraints.maxWidth >= 900
                            ? 4
                            : constraints.maxWidth >= 600
                                ? 3
                                : 2;
                        return CustomScrollView(
                          slivers: [
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                              sliver: SliverGrid.builder(
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.76,
                                ),
                                itemCount: recipes.length,
                                itemBuilder: (context, index) {
                                  final recipe = recipes[index];
                                  return GridRecipeCard(
                                    recipe: recipe,
                                    onTap: () {
                                      ref
                                          .read(activeRecipeProvider.notifier)
                                          .setRecipe(recipe);
                                      context.push('/recipe');
                                    },
                                    onRemove: () async {
                                      final ok = await ref
                                          .read(savedRecipeActionsProvider
                                              .notifier)
                                          .removeRecipe(recipe.id);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ok
                                                ? 'Removed "${recipe.name}".'
                                                : 'Could not remove recipe.',
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                            if (pantryMatches.isNotEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    112,
                                  ),
                                  child: _PantryMatchCard(
                                    matchCount: pantryMatches.length,
                                    onCookNow: () {
                                      ref
                                          .read(activeRecipeProvider.notifier)
                                          .setRecipe(pantryMatches.first);
                                      context.push('/recipe');
                                    },
                                  ),
                                ),
                              )
                            else
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 100),
                              ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CloudSyncBadge extends StatelessWidget {
  const _CloudSyncBadge({required this.savedAsync});

  final AsyncValue<List<Recipe>> savedAsync;

  @override
  Widget build(BuildContext context) {
    final Color dotColor;
    final String label;
    if (savedAsync.hasError) {
      dotColor = AppColors.error;
      label = 'Cloud sync error';
    } else if (savedAsync.isLoading) {
      dotColor = AppColors.warning;
      label = 'Syncing with cloud...';
    } else {
      dotColor = AppColors.success;
      label = 'Synced to cloud';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 7, color: dotColor),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PantryMatchCard extends StatelessWidget {
  const _PantryMatchCard({
    required this.matchCount,
    required this.onCookNow,
  });

  final int matchCount;
  final VoidCallback onCookNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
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
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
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
                  'Pantry Match Ready',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  'You have matching ingredients for $matchCount saved ${matchCount == 1 ? "recipe" : "recipes"}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onCookNow,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: const Text('Cook Now'),
          ),
        ],
      ),
    );
  }
}
