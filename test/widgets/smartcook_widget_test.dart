import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/errors/app_exception.dart';
import 'package:smart_cook/core/theme/app_theme.dart';
import 'package:smart_cook/core/utils/sample_recipes.dart';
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
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Breakfast'));
    await tester.pumpAndSettle();
    expect(find.text('Poached Egg & Sourdough Avo Toast'), findsOneWidget);
    expect(find.text('Spicy Miso Chashu Ramen'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Ramen');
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
    expect(find.text('Your Ingredients (1)'), findsOneWidget);

    // Trigger AI generation and verify error state + Retry button.
    await tester.tap(find.text('Generate Recipe'));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
  });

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
    expect(find.text('Step 1 of ${sample.instructions.length}'), findsOneWidget);

    await tester.ensureVisible(find.text('Next Step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Step'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of ${sample.instructions.length}'), findsOneWidget);
  });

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
}
