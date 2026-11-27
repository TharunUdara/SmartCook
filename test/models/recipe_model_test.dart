import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/errors/app_exception.dart';
import 'package:smart_cook/models/ingredient.dart';
import 'package:smart_cook/models/recipe.dart';
import 'package:smart_cook/services/gemini_service.dart';

void main() {
  group('Ingredient scaling', () {
    test('scales numeric and fractional quantities accurately', () {
      const garlic = Ingredient(name: 'Garlic', quantity: '2', unit: 'cloves');
      expect(
        garlic.formattedQuantity(baseServings: 2, targetServings: 4),
        '4 cloves',
      );

      const cream = Ingredient(name: 'Cream', quantity: '1/2', unit: 'cup');
      expect(
        cream.formattedQuantity(baseServings: 2, targetServings: 4),
        '1 cup',
      );
    });

    test('leaves non-numeric quantities unchanged', () {
      const salt = Ingredient(name: 'Salt', quantity: 'to taste');
      expect(
        salt.formattedQuantity(baseServings: 2, targetServings: 6),
        'to taste',
      );
    });
  });

  group('Recipe.fromAiJson & GeminiService.parseRecipeResponse', () {
    test('parses valid structured JSON into a Recipe model', () {
      final service = GeminiService();
      const rawJson = '''
```json
{
  "recipeName": "Garlic Butter Salmon",
  "description": "Pan-seared salmon in a bright garlic herb butter sauce.",
  "category": "Dinner",
  "preparationTime": 10,
  "cookingTime": 15,
  "totalTime": 25,
  "difficulty": "Medium",
  "servings": 2,
  "dietaryLabels": ["Gluten-Free"],
  "ingredients": [
    {"name": "Salmon fillets", "quantity": "2", "unit": "pieces", "isAdditional": false},
    {"name": "Butter", "quantity": "2", "unit": "tbsp", "isAdditional": true}
  ],
  "instructions": [
    "Season salmon with salt and pepper.",
    "Sear in butter for 4 minutes per side."
  ]
}
```
''';

      final recipe = service.parseRecipeResponse(rawJson);

      expect(recipe.id, isNotEmpty);
      expect(recipe.name, 'Garlic Butter Salmon');
      expect(recipe.preparationTimeMinutes, 10);
      expect(recipe.cookingTimeMinutes, 15);
      expect(recipe.totalTimeMinutes, 25);
      expect(recipe.difficulty, 'Medium');
      expect(recipe.servings, 2);
      expect(recipe.ingredients.length, 2);
      expect(recipe.ingredients.last.isAdditional, isTrue);
      expect(recipe.instructions.length, 2);
      expect(recipe.isSampleData, isFalse);
    });

    test('throws AiGenerationException when recipe name is missing', () {
      expect(
        () => Recipe.fromAiJson(
          {
            'ingredients': [
              {'name': 'Eggs', 'quantity': '2', 'unit': ''},
            ],
            'instructions': ['Cook eggs.'],
          },
          generatedId: 'id-1',
        ),
        throwsA(isA<AiGenerationException>()),
      );
    });

    test('throws AiGenerationException when ingredients are empty', () {
      expect(
        () => Recipe.fromAiJson(
          {
            'recipeName': 'Empty Dish',
            'ingredients': [],
            'instructions': ['Step 1'],
          },
          generatedId: 'id-2',
        ),
        throwsA(isA<AiGenerationException>()),
      );
    });

    test('throws AiGenerationException on malformed JSON string', () {
      final service = GeminiService();
      expect(
        () => service.parseRecipeResponse('{not valid json'),
        throwsA(isA<AiGenerationException>()),
      );
    });
  });
}
