import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../authentication/providers/auth_provider.dart';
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

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateProvider);
    final user = authAsync.value;
    final savedAsync = ref.watch(filteredSavedRecipesProvider);
    final searchQuery = ref.watch(savedSearchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Recipes'),
        actions: [
          if (user != null)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_done_rounded,
                    size: 18,
                    color: AppColors.success,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Synced',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: user == null
            ? EmptyStateView(
                icon: Icons.lock_outline_rounded,
                title: 'Sign in to sync recipes',
                subtitle:
                    'Create an account or continue as a guest to save recipes across sessions.',
                actionLabel: 'Sign In',
                onAction: () => context.push('/auth'),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) => ref
                          .read(savedSearchQueryProvider.notifier)
                          .setQuery(value),
                      decoration: InputDecoration(
                        hintText: 'Search saved recipes...',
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
                                      .read(savedSearchQueryProvider.notifier)
                                      .clear();
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: savedAsync.when(
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                      error: (error, _) => ErrorStateView(
                        message: error.toString(),
                        onRetry: () => ref.invalidate(savedRecipesStreamProvider),
                      ),
                      data: (recipes) {
                        if (recipes.isEmpty) {
                          return EmptyStateView(
                            icon: Icons.bookmark_border_rounded,
                            title: searchQuery.isNotEmpty
                                ? 'No matching saved recipes'
                                : 'No saved recipes yet',
                            subtitle: searchQuery.isNotEmpty
                                ? 'Try clearing your search query.'
                                : 'Generate a recipe with AI or bookmark a featured dish.',
                            actionLabel: searchQuery.isNotEmpty
                                ? 'Clear Search'
                                : 'Generate Recipe',
                            onAction: searchQuery.isNotEmpty
                                ? () {
                                    _searchController.clear();
                                    ref
                                        .read(savedSearchQueryProvider.notifier)
                                        .clear();
                                  }
                                : () => context.go('/generate'),
                          );
                        }

                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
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
                                    .read(savedRecipeActionsProvider.notifier)
                                    .removeRecipe(recipe.id);
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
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
