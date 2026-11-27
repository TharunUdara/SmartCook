import 'package:flutter_test/flutter_test.dart';
import 'package:smart_cook/core/utils/validators.dart';

void main() {
  group('Validators.validateIngredient', () {
    test('rejects empty and whitespace-only input', () {
      expect(
        Validators.validateIngredient('   ', existingIngredients: const []),
        isNotNull,
      );
    });

    test('rejects duplicate ingredients case-insensitively', () {
      expect(
        Validators.validateIngredient(
          '  garlic ',
          existingIngredients: const ['Garlic', 'Spinach'],
        ),
        contains('already in your list'),
      );
    });

    test('accepts valid new ingredient', () {
      expect(
        Validators.validateIngredient(
          'Cherry Tomatoes',
          existingIngredients: const ['Garlic'],
        ),
        isNull,
      );
    });
  });

  group('Auth field validators', () {
    test('validates email format', () {
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail('chef@smartcook.dev'), isNull);
    });

    test('validates password length', () {
      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword('123456'), isNull);
    });

    test('validates display name', () {
      expect(Validators.validateDisplayName('A'), isNotNull);
      expect(Validators.validateDisplayName('Chef Alex'), isNull);
    });
  });
}
