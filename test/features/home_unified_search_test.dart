import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_cook/core/theme/app_theme.dart';
import 'package:smart_cook/features/authentication/providers/auth_provider.dart';
import 'package:smart_cook/features/home/providers/home_provider.dart';
import 'package:smart_cook/features/home/screens/home_screen.dart';
import 'package:smart_cook/features/recipes/providers/recipe_generation_provider.dart';
import 'package:smart_cook/features/recipes/screens/recipe_results_screen.dart';
import 'package:smart_cook/features/saved/providers/saved_recipes_provider.dart';
import 'package:smart_cook/models/ingredient.dart';
import 'package:smart_cook/models/recipe.dart';
import 'package:smart_cook/services/firestore_service.dart';

class _FakeUser extends Fake implements User {
  _FakeUser(this._uid);

  final String _uid;

  @override
  String get uid => _uid;

  @override
  bool get isAnonymous => false;

  @override
  String? get displayName => 'Chef Tharun';
}

class _CountingFirestoreService extends FirestoreService {
  _CountingFirestoreService(this.recipes);

  final List<Recipe> recipes;
  int watchCalls = 0;

  @override
  Stream<List<Recipe>> watchSavedRecipes(String userId) {
    watchCalls++;
    return Stream.value(recipes);
  }
}

class _FailingFirestoreService extends FirestoreService {
  @override
  Stream<List<Recipe>> watchSavedRecipes(String userId) {
    return Stream.error(Exception('private backend detail'));
  }
}

void main() {
  final savedChickenCurry = Recipe(
    id: 'saved-curry-42',
    name: 'Coconut Mango Curry',
    description: 'Rich tropical dinner with aromatic spices.',
    ingredients: const [
      Ingredient(name: 'Chicken Thighs', quantity: '500', unit: 'g'),
      Ingredient(name: 'Coconut Milk', quantity: '400', unit: 'ml'),
    ],
    instructions: const ['Sear chicken', 'Simmer in coconut milk'],
    preparationTimeMinutes: 10,
    cookingTimeMinutes: 25,
    totalTimeMinutes: 35,
    difficulty: 'Easy',
    servings: 4,
    category: 'Dinner',
    dietaryLabels: const ['Gluten-Free', 'Dairy-Free'],
  );

  final savedAvocadoBowl = Recipe(
    id: 'saved-bowl-77',
    name: 'Matcha Berry Smoothie Bowl',
    description: 'Energizing morning bowl.',
    ingredients: const [
      Ingredient(name: 'Matcha Powder', quantity: '1', unit: 'tsp'),
      Ingredient(name: 'Blueberries', quantity: '1', unit: 'cup'),
    ],
    instructions: const ['Blend and serve'],
    preparationTimeMinutes: 5,
    cookingTimeMinutes: 0,
    totalTimeMinutes: 5,
    difficulty: 'Easy',
    servings: 1,
    category: 'Breakfast',
    dietaryLabels: const ['Vegan'],
  );

  Widget buildHome({
    required User? user,
    required FirestoreService firestoreService,
    void Function(Recipe?)? onOpenedRecipe,
    VoidCallback? onAuthPushed,
  }) {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/recipe',
          builder: (context, state) => Consumer(
            builder: (context, ref, _) {
              onOpenedRecipe?.call(ref.read(activeRecipeProvider));
              return const RecipeResultsScreen();
            },
          ),
        ),
        GoRoute(
          path: '/auth',
          builder: (context, state) {
            onAuthPushed?.call();
            return const Scaffold(body: Text('Auth Screen'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(user)),
        firestoreServiceProvider.overrideWithValue(firestoreService),
      ],
      child: MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
      ),
    );
  }

  group('matchesRecipeQuery', () {
    test('matches title, description, ingredients, category, and tags case-insensitively', () {
      expect(matchesRecipeQuery(savedChickenCurry, 'coconut'), isTrue);
      expect(matchesRecipeQuery(savedChickenCurry, 'TROPICAL'), isTrue);
      expect(matchesRecipeQuery(savedChickenCurry, 'chicken'), isTrue);
      expect(matchesRecipeQuery(savedChickenCurry, 'dInNeR'), isTrue);
      expect(matchesRecipeQuery(savedChickenCurry, 'gluten-free'), isTrue);
      expect(matchesRecipeQuery(savedChickenCurry, 'chocolate'), isFalse);
    });
  });

  group('Home unified search', () {
    testWidgets('saved recipe errors do not expose raw exception details', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHome(
          user: _FakeUser('user-1'),
          firestoreService: _FailingFirestoreService(),
        ),
      );
      await tester.enterText(find.byType(TextField), 'recipe');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(
        find.text('Could not load saved recipes. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('private backend detail'), findsNothing);
    });

    testWidgets('featured carousel recenters at both ends', (tester) async {
      final providerContainer = ProviderContainer();
      final featuredCount = providerContainer
          .read(featuredRecipesProvider)
          .length;
      providerContainer.dispose();

      expect(featuredCount, greaterThan(0));

      await tester.pumpWidget(
        buildHome(user: null, firestoreService: _CountingFirestoreService([])),
      );
      await tester.pumpAndSettle();

      final controller = tester
          .widget<PageView>(find.byType(PageView))
          .controller!;
      controller.jumpToPage(featuredCount * 2);
      await tester.pumpAndSettle();
      expect(controller.page, closeTo(featuredCount.toDouble(), 0.01));

      controller.jumpToPage(featuredCount - 1);
      await tester.pumpAndSettle();
      expect(
        controller.page,
        closeTo((featuredCount * 2 - 1).toDouble(), 0.01),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'logged-out user searches discover recipes and sees Sign In prompt for saved',
      (tester) async {
        final firestore = _CountingFirestoreService([savedChickenCurry]);
        var authPushed = false;

        await tester.pumpWidget(
          buildHome(
            user: null,
            firestoreService: firestore,
            onAuthPushed: () => authPushed = true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Ramen');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.text('Your Saved Recipes'), findsOneWidget);
        expect(
          find.text('Sign in to search your cloud library'),
          findsOneWidget,
        );
        expect(find.text('Discover Recipes'), findsOneWidget);
        expect(find.text('Spicy Miso Chashu Ramen'), findsOneWidget);
        expect(firestore.watchCalls, 0);

        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(authPushed, isTrue);
      },
    );

    testWidgets(
      'logged-in user searches saved & discover recipes, matches ingredient & case-insensitively, '
      'debounces without extra Firestore reads, and opens saved recipe with preserved ID',
      (tester) async {
        final firestore = _CountingFirestoreService([
          savedChickenCurry,
          savedAvocadoBowl,
        ]);
        Recipe? openedRecipe;

        await tester.pumpWidget(
          buildHome(
            user: _FakeUser('uid-1'),
            firestoreService: firestore,
            onOpenedRecipe: (r) => openedRecipe = r,
          ),
        );
        await tester.pumpAndSettle();
        expect(firestore.watchCalls, 1);

        // Type character-by-character before 300ms debounce expires -> no extra reads.
        await tester.enterText(find.byType(TextField), 'c');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(find.byType(TextField), 'ch');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(find.byType(TextField), 'CHICKEN');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        // Still only 1 Firestore stream subscription.
        expect(firestore.watchCalls, 1);

        // Matches saved recipe by ingredient ("Chicken Thighs") AND discover ("Creamy Garlic Spinach Skillet Chicken").
        expect(find.text('Your Saved Recipes'), findsOneWidget);
        expect(find.text('Coconut Mango Curry'), findsOneWidget);
        expect(find.text('Saved'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Creamy Garlic Spinach Skillet Chicken'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Discover Recipes'), findsOneWidget);
        expect(
          find.text('Creamy Garlic Spinach Skillet Chicken'),
          findsOneWidget,
        );

        // Scroll back up and open saved recipe, verifying ID is preserved without AI generation.
        await tester.scrollUntilVisible(
          find.text('Coconut Mango Curry'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Coconut Mango Curry'));
        await tester.pumpAndSettle();
        expect(openedRecipe?.id, 'saved-curry-42');
        expect(find.text('Coconut Mango Curry'), findsOneWidget);
      },
    );

    testWidgets(
      'shows empty state when neither saved nor discover recipes match',
      (tester) async {
        final firestore = _CountingFirestoreService([savedChickenCurry]);

        await tester.pumpWidget(
          buildHome(user: _FakeUser('uid-1'), firestoreService: firestore),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'zzznonexistent');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(find.text('No matching recipes'), findsOneWidget);
        expect(find.text('Generate with AI'), findsOneWidget);
      },
    );

    testWidgets('searches saved-only recipe without appearing in discover', (
      tester,
    ) async {
      final firestore = _CountingFirestoreService([
        savedChickenCurry,
        savedAvocadoBowl,
      ]);

      await tester.pumpWidget(
        buildHome(user: _FakeUser('uid-1'), firestoreService: firestore),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'matcha');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Matcha Berry Smoothie Bowl'), findsOneWidget);
      expect(find.text('No discover recipes match "matcha".'), findsOneWidget);
    });
  });
}
