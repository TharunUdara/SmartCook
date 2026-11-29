import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_cook/core/errors/app_exception.dart';
import 'package:smart_cook/core/theme/app_theme.dart';
import 'package:smart_cook/core/utils/sample_recipes.dart';
import 'package:smart_cook/features/authentication/providers/auth_provider.dart';
import 'package:smart_cook/features/home/screens/home_screen.dart';
import 'package:smart_cook/features/ingredients/screens/ingredient_input_screen.dart';
import 'package:smart_cook/features/recipes/providers/recipe_generation_provider.dart';
import 'package:smart_cook/features/recipes/screens/recipe_results_screen.dart';
import 'package:smart_cook/features/saved/providers/saved_recipes_provider.dart';
import 'package:smart_cook/features/saved/screens/saved_recipes_screen.dart';
import 'package:smart_cook/main.dart';
import 'package:smart_cook/models/recipe.dart';
import 'package:smart_cook/services/gemini_service.dart';

class _FailingGeminiService extends GeminiService {
  @override
  Future<Recipe> generateRecipe({
    required List<String> ingredients,
    required int servings,
    String dietaryPreference = 'None',
    List<String> excludedIngredients = const [],
  }) async {
    throw const AiGenerationException('Simulated AI failure for testing.');
  }
}

void main() {
  testWidgets('SmartCookApp renders bottom navigation and switches tabs', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SmartCookApp()));
    await tester.pumpAndSettle();

    expect(find.text('SmartCook'), findsOneWidget);
    expect(find.text('What are we cooking today?'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);

    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();
    expect(find.text('What ingredients do you have?'), findsOneWidget);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved Recipes'), findsOneWidget);
  });

  testWidgets('HomeScreen filters recipes by category and search query', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.darkTheme, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Breakfast'));
    await tester.pumpAndSettle();
    expect(find.text('Poached Egg & Sourdough Avo Toast'), findsWidgets);
    expect(find.text('Spicy Miso Chashu Ramen'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Ramen');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Spicy Miso Chashu Ramen'), findsWidgets);
  });

  testWidgets(
    'IngredientInputScreen adds/removes ingredients and surfaces AI error state',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            geminiServiceProvider.overrideWithValue(_FailingGeminiService()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const IngredientInputScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Prevent empty submission.
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter an ingredient name.'), findsOneWidget);

      // Add valid ingredient.
      await tester.enterText(find.byType(TextField).first, 'Spinach');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('In Your Pantry'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // Trigger AI generation and verify error state + Retry button.
      await tester.ensureVisible(find.text('Generate Recipe'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generate Recipe'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
    },
  );

  testWidgets(
    'RecipeResultsScreen scales servings, ticks ingredients, and advances steps',
    (tester) async {
      final sample = SampleRecipes.all.first;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeRecipeProvider.overrideWith(() {
              final notifier = ActiveRecipeNotifier();
              return notifier;
            }),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (ref.read(activeRecipeProvider) == null) {
                  ref.read(activeRecipeProvider.notifier).setRecipe(sample);
                }
              });
              return MaterialApp(
                theme: AppTheme.darkTheme,
                home: const RecipeResultsScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(sample.name), findsOneWidget);
      expect(
        find.text('Step 1 of ${sample.instructions.length}'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Next Step'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next Step'));
      await tester.pumpAndSettle();
      expect(
        find.text('Step 2 of ${sample.instructions.length}'),
        findsOneWidget,
      );
    },
  );

  testWidgets('SavedRecipesScreen shows sign-in empty state when signed out', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          savedRecipesStreamProvider.overrideWith(
            (ref) => Stream.value(const []),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const SavedRecipesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to sync recipes'), findsOneWidget);
  });

  // ─── Sign-in banner UX & auto-dismiss tests ───────────────────────────────

  /// Builds a [RecipeResultsScreen] inside a real [GoRouter] with a `/home`
  /// root and `/recipe` pushed on top so back-navigation (Test E) works
  /// identically to the live app.
  Widget buildRecipeScreen({
    User? mockUser,
    List<Recipe> savedRecipes = const [],
    required Recipe recipe,
    void Function()? onAuthRoute,
    SavedRecipeActionsNotifier Function()? savedActionsOverride,
  }) {
    final router = GoRouter(
      initialLocation: '/home/recipe',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('Home')),
          routes: [
            GoRoute(
              path: 'recipe',
              builder: (context, state) => const RecipeResultsScreen(),
            ),
          ],
        ),
        GoRoute(
          path: '/auth',
          builder: (context, state) {
            onAuthRoute?.call();
            return const Scaffold(body: Text('Auth Screen'));
          },
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        authStateProvider.overrideWith((ref) => Stream.value(mockUser)),
        savedRecipesStreamProvider.overrideWith(
          (ref) => Stream.value(savedRecipes),
        ),
        if (savedActionsOverride != null)
          savedRecipeActionsProvider.overrideWith(savedActionsOverride),
        activeRecipeProvider.overrideWith(() {
          final n = ActiveRecipeNotifier();
          return n;
        }),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (ref.read(activeRecipeProvider) == null) {
              ref.read(activeRecipeProvider.notifier).setRecipe(recipe);
            }
          });
          return MaterialApp.router(
            theme: AppTheme.darkTheme,
            routerConfig: router,
          );
        },
      ),
    );
  }

  testWidgets(
    'Tests A & B: unauthenticated save shows banner and auto-dismisses after 5s',
    (tester) async {
      final sample = SampleRecipes.all.first;
      await tester.pumpWidget(
        buildRecipeScreen(mockUser: null, recipe: sample),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );
      expect(find.text('Sign In'), findsOneWidget);

      // Still visible just before 5 seconds.
      await tester.pump(const Duration(seconds: 4, milliseconds: 900));
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );

      // Past 5 seconds + exit animation -> dismissed automatically.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Test C: pressing Sign In before 5s dismisses banner and opens /auth',
    (tester) async {
      final sample = SampleRecipes.all.first;
      var authRoutePushed = false;

      await tester.pumpWidget(
        buildRecipeScreen(
          mockUser: null,
          recipe: sample,
          onAuthRoute: () => authRoutePushed = true,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Sign In'), findsOneWidget);

      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(authRoutePushed, isTrue);
      expect(find.text('Auth Screen'), findsOneWidget);
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'RecipeResultsScreen – tapping bookmark twice shows only one snackbar',
    (tester) async {
      final sample = SampleRecipes.all.first;
      await tester.pumpWidget(
        buildRecipeScreen(mockUser: null, recipe: sample),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );

      // Clean up the 5s timer before test ends.
      await tester.pump(const Duration(seconds: 5, milliseconds: 100));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Test D: pressing Save again after auto-dismiss shows a fresh 5s banner',
    (tester) async {
      final sample = SampleRecipes.all.first;
      await tester.pumpWidget(
        buildRecipeScreen(mockUser: null, recipe: sample),
      );
      await tester.pumpAndSettle();

      // First save attempt.
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );

      // Wait for 5s auto-dismiss.
      await tester.pump(const Duration(seconds: 5, milliseconds: 100));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );

      // Second save attempt -> fresh banner appears and expires after 5s.
      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5, milliseconds: 100));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Test E: navigating away while banner is visible dismisses it cleanly',
    (tester) async {
      final sample = SampleRecipes.all.first;
      await tester.pumpWidget(
        buildRecipeScreen(mockUser: null, recipe: sample),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsOneWidget,
      );

      // Tap the AppBar back button to pop RecipeResultsScreen while banner is visible.
      await tester.tap(find.byIcon(Icons.arrow_back_rounded).first);
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );
      // Advance past 5s to ensure cancelled timer does not fire after dispose.
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'Test F: logged-in user pressing Save saves normally without sign-in banner',
    (tester) async {
      final sample = SampleRecipes.all.first;
      final fakeUser = _FakeUser();
      await tester.pumpWidget(
        buildRecipeScreen(
          mockUser: fakeUser,
          recipe: sample,
          savedActionsOverride: () => _FakeSavedRecipeActionsNotifier(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
      await tester.pumpAndSettle();

      expect(
        find.text('Sign in to save recipes to your cloud library.'),
        findsNothing,
      );
      expect(
        find.text('Saved "${sample.name}" to your library.'),
        findsOneWidget,
      );
    },
  );
}

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'test-user-123';
}

class _FakeSavedRecipeActionsNotifier extends SavedRecipeActionsNotifier {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  @override
  Future<SaveToggleOutcome> toggleSave(
    Recipe recipe, {
    required bool isCurrentlySaved,
  }) async {
    return SaveToggleOutcome.saved;
  }
}
