import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../models/recipe.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass/glass_filter_chip.dart';
import '../../../shared/widgets/glass/glass_search_bar.dart';
import '../../../shared/widgets/glass/liquid_glass_surface.dart';
import '../../../shared/widgets/loading/recipe_card_skeleton.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../../shared/widgets/recipe_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../ingredients/providers/ingredient_provider.dart';
import '../../recipes/providers/recipe_generation_provider.dart';
import '../../saved/providers/saved_recipes_provider.dart';
import '../providers/home_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final _searchController = TextEditingController();
  // Virtual index multiplier for seamless infinite looping.
  static const int _carouselLoopMultiplier = 500;
  late final PageController _carouselController;

  Timer? _searchDebounce;
  Timer? _carouselTimer;
  // Tracks the logical (real) page index shown to the user.
  int _currentCarouselPage = 0;
  bool _isUserInteracting = false;
  bool _isAppActive = true;

  @override
  void initState() {
    super.initState();
    // Build the PageController with an initial virtual midpoint page so that
    // the carousel can loop infinitely in both directions.
    final featuredCount = ref.read(featuredRecipesProvider).length;
    final initialVirtualPage =
        featuredCount > 0 ? featuredCount * _carouselLoopMultiplier : 0;
    _carouselController = PageController(
      viewportFraction: 0.84,
      initialPage: initialVirtualPage,
    );
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.listenManual(selectedCategoryProvider, (previous, next) {
        if (previous != next) {
          _resetCarousel();
        }
      });
      _startCarouselTimer();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (active == _isAppActive) return;
    _isAppActive = active;
    if (_isAppActive) {
      _startCarouselTimer();
    } else {
      _stopCarouselTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _stopCarouselTimer();
    _carouselController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _stopCarouselTimer() {
    _carouselTimer?.cancel();
    _carouselTimer = null;
  }

  void _startCarouselTimer() {
    _stopCarouselTimer();
    if (!_isAppActive || _isUserInteracting || !mounted) return;
    _carouselTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_isAppActive || _isUserInteracting) return;
      final featuredCount = ref.read(featuredRecipesProvider).length;
      if (featuredCount <= 1 || !_carouselController.hasClients) return;

      // Advance by one virtual page — the modulo mapping handles the loop.
      final nextVirtualPage =
          (_carouselController.page?.round() ?? 0) + 1;
      _carouselController.animateToPage(
        nextVirtualPage,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _resetCarousel() {
    if (!mounted) return;
    setState(() => _currentCarouselPage = 0);
    if (_carouselController.hasClients) {
      final featuredCount = ref.read(featuredRecipesProvider).length;
      final midpoint =
          featuredCount > 0 ? featuredCount * _carouselLoopMultiplier : 0;
      _carouselController.jumpToPage(midpoint);
    }
    _startCarouselTimer();
  }

  void _jumpToCarouselPage(int realIndex) {
    if (!_carouselController.hasClients) return;
    // Compute the nearest virtual page that maps to realIndex.
    final currentVirtual = _carouselController.page?.round() ?? 0;
    final featuredCount = ref.read(featuredRecipesProvider).length;
    if (featuredCount == 0) return;
    final currentReal = currentVirtual % featuredCount;
    final delta = (realIndex - currentReal + featuredCount) % featuredCount;
    final targetVirtual = currentVirtual + delta;
    _carouselController.animateToPage(
      targetVirtual,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
    _startCarouselTimer();
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      ref.read(homeSearchQueryProvider.notifier).setQuery(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    ref.read(homeSearchQueryProvider.notifier).clear();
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
    final isSearching = searchQuery.trim().isNotEmpty;
    final featuredRecipes = ref.watch(featuredRecipesProvider);
    final popularRecipes = ref.watch(filteredRecipesProvider);
    final savedSearchAsync = ref.watch(savedHomeSearchResultsProvider);
    final savedRecipes = ref.watch(savedRecipesStreamProvider).value ?? const [];
    final savedIds = savedRecipes.map((r) => r.id).toSet();
    final savedNames = savedRecipes.map((r) => r.name.toLowerCase()).toSet();
    final currentUser = ref.watch(authStateProvider).value;
    final pantryCount = ref.watch(ingredientInputProvider).ingredients.length;

    final safeCarouselIndex = featuredRecipes.isEmpty
        ? 0
        : _currentCarouselPage.clamp(0, featuredRecipes.length - 1);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: Brand left, Avatar + AI Chef stacked right
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.primary,
                                      Color(0xFFFF6D1F),
                                    ],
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
                            ],
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          onPressed: () => context.push('/auth'),
                          tooltip: currentUser == null
                              ? 'Sign in'
                              : 'Account settings',
                          icon: currentUser == null
                              ? const CircleAvatar(
                                  radius: 18,
                                  backgroundColor:
                                      AppColors.surfaceElevated,
                                  child: Icon(
                                    Icons.person_outline_rounded,
                                    color: AppColors.textSecondary,
                                    size: 20,
                                  ),
                                )
                              : ProfileAvatar(
                                  avatarId:
                                      ref.watch(selectedAvatarIdProvider),
                                  radius: 18,
                                  showBorder: true,
                                  borderColor: AppColors.primary,
                                  borderWidth: 1.5,
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                    // Dynamic greeting heading + AI Chef pill side by side.
                    Builder(builder: (context) {
                      final firstName = currentUser?.displayName
                          ?.split(' ')
                          .firstWhere((s) => s.isNotEmpty,
                              orElse: () => '');
                      final greeting = (firstName != null &&
                              firstName.isNotEmpty)
                          ? '$firstName, what are we cooking today?'
                          : 'What are we cooking today?';
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              greeting,
                              style:
                                  Theme.of(context).textTheme.headlineLarge,
                            ),
                          ),
                          const SizedBox(width: 10),
                          _HeaderAiChefButton(
                            onTap: () => context.go('/generate'),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 6),
                    Text(
                      'Explore AI-tailored recipes for your ingredients.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    GlassSearchBar(
                      controller: _searchController,
                      hintText: 'Search saved & discover recipes...',
                      onChanged: _onSearchChanged,
                      onClear: _clearSearch,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 38,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConstants.foodCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = AppConstants.foodCategories[index];
                    final isSelected = category == selectedCategory;
                    return GlassFilterChip(
                      label: category,
                      selected: isSelected,
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .select(category),
                    );
                  },
                ),
              ),
            ),
            if (isSearching) ...[
              ..._buildUnifiedSearchSlivers(
                context: context,
                currentUserSignedIn: currentUser != null,
                searchQuery: searchQuery.trim(),
                savedSearchAsync: savedSearchAsync,
                discoverRecipes: popularRecipes,
                savedIds: savedIds,
                savedNames: savedNames,
              ),
            ] else ...[
              if (featuredRecipes.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                    child: Row(
                      children: [
                        Text(
                          'Featured Recipes',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 300,
                        child: Listener(
                          onPointerDown: (_) {
                            _isUserInteracting = true;
                            _stopCarouselTimer();
                          },
                          onPointerUp: (_) {
                            _isUserInteracting = false;
                            _startCarouselTimer();
                          },
                          onPointerCancel: (_) {
                            _isUserInteracting = false;
                            _startCarouselTimer();
                          },
                          child: NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification is ScrollStartNotification &&
                                  notification.dragDetails != null) {
                                _isUserInteracting = true;
                                _stopCarouselTimer();
                              } else if (notification
                                  is ScrollEndNotification) {
                                _isUserInteracting = false;
                                _startCarouselTimer();
                              }
                              return false;
                            },
                            child: PageView.builder(
                              controller: _carouselController,
                              padEnds: true,
                              // Huge virtual item count for seamless infinite
                              // looping; actual index derived via modulo.
                              itemCount: featuredRecipes.length *
                                  (_carouselLoopMultiplier * 2),
                              onPageChanged: (virtualIndex) {
                                if (!mounted) return;
                                final realIndex =
                                    virtualIndex % featuredRecipes.length;
                                setState(
                                    () => _currentCarouselPage = realIndex);
                              },
                              itemBuilder: (context, virtualIndex) {
                                final realIndex =
                                    virtualIndex % featuredRecipes.length;
                                final recipe = featuredRecipes[realIndex];
                                final isSaved =
                                    savedIds.contains(recipe.id) ||
                                        savedNames.contains(
                                            recipe.name.toLowerCase());
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6),
                                  child: FeaturedRecipeCard(
                                    width: double.infinity,
                                    recipe: recipe,
                                    isSaved: isSaved,
                                    onTap: () => _openRecipe(recipe),
                                    onToggleSave: () =>
                                        _toggleSave(recipe, isSaved),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (featuredRecipes.length > 1) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children:
                              List.generate(featuredRecipes.length, (index) {
                            final isActive = index == safeCarouselIndex;
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _jumpToCarouselPage(index),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  width: isActive ? 24 : 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: isActive
                                        ? AppColors.primary
                                        : AppColors.textMuted
                                            .withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: _LeftoversBannerCard(
                    pantryCount: pantryCount,
                    onGenerate: () => context.go('/generate'),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                  child: Row(
                    children: [
                      Text(
                        'Popular Recipes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 12,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 3),
                            Text(
                              'Trending',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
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
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 100),
                    child: EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'No matching recipes',
                      subtitle:
                          'Try a different category or generate a custom recipe with AI.',
                      actionLabel: 'Generate with AI',
                      onAction: () => context.go('/generate'),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                  sliver: SliverList.separated(
                    itemCount: popularRecipes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final recipe = popularRecipes[index];
                      final isSaved = savedIds.contains(recipe.id) ||
                          savedNames.contains(recipe.name.toLowerCase());
                      return CompactRecipeCard(
                        recipe: recipe,
                        isSaved: isSaved,
                        onTap: () => _openRecipe(recipe),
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

  List<Widget> _buildUnifiedSearchSlivers({
    required BuildContext context,
    required bool currentUserSignedIn,
    required String searchQuery,
    required AsyncValue<List<Recipe>> savedSearchAsync,
    required List<Recipe> discoverRecipes,
    required Set<String> savedIds,
    required Set<String> savedNames,
  }) {
    final savedResults = savedSearchAsync.value ?? const <Recipe>[];
    final hasAnyResults =
        (currentUserSignedIn && savedResults.isNotEmpty) ||
            discoverRecipes.isNotEmpty;
    final showCombinedEmptyState = !hasAnyResults &&
        (!currentUserSignedIn ||
            (!savedSearchAsync.isLoading && !savedSearchAsync.hasError));

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Saved Recipes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (currentUserSignedIn && savedSearchAsync.hasValue)
                Text(
                  '${savedResults.length} saved',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
      if (!currentUserSignedIn)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sign in to search your cloud library',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Your personal saved recipes are only visible when signed in.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => context.push('/auth'),
                      child: const Text('Sign In'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
      else
        savedSearchAsync.when(
          loading: () => const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: RecipeCardSkeleton(height: 108),
            ),
          ),
          error: (err, _) => SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Could not load saved recipes: $err',
                    style: const TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ),
              ),
            ),
          ),
          data: (recipes) {
            if (recipes.isEmpty) {
              if (showCombinedEmptyState) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'No saved recipes match "$searchQuery".',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.separated(
                itemCount: recipes.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final recipe = recipes[index];
                  return CompactRecipeCard(
                    recipe: recipe,
                    isSaved: true,
                    onTap: () => _openRecipe(recipe),
                  );
                },
              ),
            );
          },
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Discover Recipes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                '${discoverRecipes.length} dishes',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
      if (showCombinedEmptyState)
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 100),
            child: EmptyStateView(
              icon: Icons.search_off_rounded,
              title: 'No matching recipes',
              subtitle:
                  'No saved or discover recipes match "$searchQuery". Try another term or generate one with AI.',
              actionLabel: 'Generate with AI',
              onAction: () => context.go('/generate'),
            ),
          ),
        )
      else if (discoverRecipes.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
            child: Text(
              'No discover recipes match "$searchQuery".',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
          sliver: SliverList.separated(
            itemCount: discoverRecipes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final recipe = discoverRecipes[index];
              final isSaved = savedIds.contains(recipe.id) ||
                  savedNames.contains(recipe.name.toLowerCase());
              return CompactRecipeCard(
                recipe: recipe,
                isSaved: isSaved,
                onTap: () => _openRecipe(recipe),
              );
            },
          ),
        ),
    ];
  }
}

class _HeaderAiChefButton extends StatelessWidget {
  const _HeaderAiChefButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassSurface(
      blurSigma: 14,
      borderRadius: BorderRadius.circular(999),
      tintColor: AppColors.primary.withValues(alpha: 0.16),
      borderColor: AppColors.primary.withValues(alpha: 0.45),
      showShadow: false,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: AppColors.primary,
                ),
                SizedBox(width: 5),
                Text(
                  'AI Chef',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LeftoversBannerCard extends StatelessWidget {
  const _LeftoversBannerCard({
    required this.pantryCount,
    required this.onGenerate,
  });

  final int pantryCount;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final hasReadyItems = pantryCount >= 3;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(
              Icons.kitchen_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Have 3+ leftovers?',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (hasReadyItems) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Ready',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  pantryCount > 0
                      ? '$pantryCount pantry items added. Let SmartCook craft a dinner plan.'
                      : 'Let SmartCook auto-generate a dinner plan from your pantry.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: onGenerate,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 42),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }
}
