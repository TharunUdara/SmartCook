/// Application-wide constants for SmartCook.
abstract final class AppConstants {
  static const String appName = 'SmartCook';
  static const String appTagline = 'AI-Powered Culinary Assistant';

  /// Stable Gemini model via Firebase AI Logic.
  static const String geminiModelName = 'gemini-3.5-flash-lite';
  static const Duration aiRequestTimeout = Duration(seconds: 60);

  static const List<String> foodCategories = [
    'All',
    'Breakfast',
    'Lunch',
    'Dinner',
    'Desserts',
    'Snacks',
  ];

  static const List<String> dietaryPreferences = [
    'None',
    'Vegetarian',
    'Vegan',
    'Keto',
    'Gluten-Free',
    'High-Protein',
    'Dairy-Free',
  ];

  static const List<String> suggestedIngredients = [
    'Chicken Breast',
    'Garlic',
    'Onion',
    'Spinach',
    'Cherry Tomatoes',
    'Olive Oil',
    'Eggs',
    'Pasta',
    'Rice',
    'Lemon',
    'Parmesan',
    'Avocado',
    'Salmon',
    'Mushrooms',
  ];

  static const List<String> recipeImages = [
    'assets/images/tuscan_salmon.jpg',
    'assets/images/avocado_toast.jpg',
    'assets/images/miso_ramen.jpg',
    'assets/images/garlic_chicken.jpg',
  ];
}
