import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import 'ingredient.dart';

/// Structured recipe domain model used across Home, AI Generation, Results, and Saved Recipes.
class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.instructions,
    required this.preparationTimeMinutes,
    required this.cookingTimeMinutes,
    required this.totalTimeMinutes,
    required this.difficulty,
    required this.servings,
    this.category = 'Dinner',
    this.dietaryLabels = const [],
    this.imageAsset = 'assets/images/garlic_chicken.jpg',
    this.isFeatured = false,
    this.isSampleData = false,
    this.createdAt,
  });

  final String id;
  final String name;
  final String description;
  final List<Ingredient> ingredients;
  final List<String> instructions;
  final int preparationTimeMinutes;
  final int cookingTimeMinutes;
  final int totalTimeMinutes;
  final String difficulty;
  final int servings;
  final String category;
  final List<String> dietaryLabels;
  final String imageAsset;
  final bool isFeatured;
  final bool isSampleData;
  final DateTime? createdAt;

  Recipe copyWith({
    String? id,
    String? name,
    String? description,
    List<Ingredient>? ingredients,
    List<String>? instructions,
    int? preparationTimeMinutes,
    int? cookingTimeMinutes,
    int? totalTimeMinutes,
    String? difficulty,
    int? servings,
    String? category,
    List<String>? dietaryLabels,
    String? imageAsset,
    bool? isFeatured,
    bool? isSampleData,
    DateTime? createdAt,
  }) {
    return Recipe(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      instructions: instructions ?? this.instructions,
      preparationTimeMinutes:
          preparationTimeMinutes ?? this.preparationTimeMinutes,
      cookingTimeMinutes: cookingTimeMinutes ?? this.cookingTimeMinutes,
      totalTimeMinutes: totalTimeMinutes ?? this.totalTimeMinutes,
      difficulty: difficulty ?? this.difficulty,
      servings: servings ?? this.servings,
      category: category ?? this.category,
      dietaryLabels: dietaryLabels ?? this.dietaryLabels,
      imageAsset: imageAsset ?? this.imageAsset,
      isFeatured: isFeatured ?? this.isFeatured,
      isSampleData: isSampleData ?? this.isSampleData,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Parses and validates a structured AI JSON response into a [Recipe].
  /// Throws [AiGenerationException] when required fields are missing or malformed.
  factory Recipe.fromAiJson(
    Map<String, dynamic> json, {
    required String generatedId,
  }) {
    final name = (json['recipeName'] ?? json['name'] ?? '').toString().trim();
    final description = (json['description'] ?? '').toString().trim();

    if (name.isEmpty) {
      throw const AiGenerationException(
        'AI returned an incomplete recipe without a title. Please try again.',
        code: 'invalid-recipe-name',
      );
    }

    final rawIngredients = json['ingredients'];
    if (rawIngredients is! List || rawIngredients.isEmpty) {
      throw const AiGenerationException(
        'AI returned a recipe without ingredients. Please try again.',
        code: 'invalid-recipe-ingredients',
      );
    }

    final ingredients = rawIngredients
        .whereType<Map>()
        .map((e) => Ingredient.fromJson(Map<String, dynamic>.from(e)))
        .where((i) => i.name.isNotEmpty)
        .toList();

    if (ingredients.isEmpty) {
      throw const AiGenerationException(
        'AI returned malformed ingredient data. Please try again.',
        code: 'malformed-ingredients',
      );
    }

    final rawInstructions = json['instructions'];
    if (rawInstructions is! List || rawInstructions.isEmpty) {
      throw const AiGenerationException(
        'AI returned a recipe without cooking steps. Please try again.',
        code: 'invalid-recipe-instructions',
      );
    }

    final instructions = rawInstructions
        .map((e) => e.toString().trim())
        .where((step) => step.isNotEmpty)
        .toList();

    if (instructions.isEmpty) {
      throw const AiGenerationException(
        'AI returned empty cooking instructions. Please try again.',
        code: 'empty-instructions',
      );
    }

    final prepTime = _parsePositiveInt(json['preparationTime'], fallback: 10);
    final cookTime = _parsePositiveInt(json['cookingTime'], fallback: 20);
    final totalTime = _parsePositiveInt(
      json['totalTime'],
      fallback: prepTime + cookTime,
    );
    final servings = _parsePositiveInt(json['servings'], fallback: 2);
    final difficulty = _normalizeDifficulty(json['difficulty']?.toString());
    final category = _normalizeCategory(json['category']?.toString());

    final dietaryLabels = (json['dietaryLabels'] is List)
        ? (json['dietaryLabels'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    return Recipe(
      id: (json['id']?.toString().trim().isNotEmpty == true)
          ? json['id'].toString().trim()
          : generatedId,
      name: name,
      description: description.isEmpty
          ? 'AI-crafted recipe tailored to your ingredients.'
          : description,
      ingredients: ingredients,
      instructions: instructions,
      preparationTimeMinutes: prepTime,
      cookingTimeMinutes: cookTime,
      totalTimeMinutes: totalTime,
      difficulty: difficulty,
      servings: servings,
      category: category,
      dietaryLabels: dietaryLabels,
      imageAsset: _selectImageForRecipe(name, category),
      isSampleData: false,
      createdAt: DateTime.now(),
    );
  }

  factory Recipe.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return Recipe.fromMap(data, idOverride: doc.id);
  }

  factory Recipe.fromMap(Map<String, dynamic> data, {String? idOverride}) {
    final rawIngredients = data['ingredients'];
    final ingredients = rawIngredients is List
        ? rawIngredients
            .whereType<Map>()
            .map((e) => Ingredient.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <Ingredient>[];

    final rawInstructions = data['instructions'];
    final instructions = rawInstructions is List
        ? rawInstructions.map((e) => e.toString()).toList()
        : <String>[];

    final rawDietary = data['dietaryLabels'];
    final dietaryLabels = rawDietary is List
        ? rawDietary.map((e) => e.toString()).toList()
        : <String>[];

    final prepTime = _parsePositiveInt(data['preparationTime'], fallback: 10);
    final cookTime = _parsePositiveInt(data['cookingTime'], fallback: 20);
    final totalTime = _parsePositiveInt(
      data['totalTime'],
      fallback: prepTime + cookTime,
    );

    final rawCreatedAt = data['createdAt'];
    DateTime? createdAt;
    if (rawCreatedAt is Timestamp) {
      createdAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      createdAt = DateTime.tryParse(rawCreatedAt);
    }

    return Recipe(
      id: idOverride ?? (data['id']?.toString() ?? ''),
      name: (data['recipeName'] ?? data['name'] ?? 'Untitled Recipe').toString(),
      description: (data['description'] ?? '').toString(),
      ingredients: ingredients,
      instructions: instructions,
      preparationTimeMinutes: prepTime,
      cookingTimeMinutes: cookTime,
      totalTimeMinutes: totalTime,
      difficulty: _normalizeDifficulty(data['difficulty']?.toString()),
      servings: _parsePositiveInt(data['servings'], fallback: 2),
      category: _normalizeCategory(data['category']?.toString()),
      dietaryLabels: dietaryLabels,
      imageAsset: (data['imageAsset']?.toString().isNotEmpty == true)
          ? data['imageAsset'].toString()
          : AppConstants.recipeImages.last,
      isFeatured: data['isFeatured'] == true,
      isSampleData: data['isSampleData'] == true,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'id': id,
      'recipeName': name,
      'description': description,
      'ingredients': ingredients.map((e) => e.toJson()).toList(),
      'instructions': instructions,
      'preparationTime': preparationTimeMinutes,
      'cookingTime': cookingTimeMinutes,
      'totalTime': totalTimeMinutes,
      'difficulty': difficulty,
      'servings': servings,
      'category': category,
      'dietaryLabels': dietaryLabels,
      'imageAsset': imageAsset,
      'isSampleData': isSampleData,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  static int _parsePositiveInt(dynamic value, {required int fallback}) {
    if (value is int && value > 0) return value;
    if (value is num && value > 0) return value.round();
    if (value is String) {
      final match = RegExp(r'\d+').firstMatch(value);
      if (match != null) {
        final parsed = int.tryParse(match.group(0)!);
        if (parsed != null && parsed > 0) return parsed;
      }
    }
    return fallback;
  }

  static String _normalizeDifficulty(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    if (lower.contains('hard') || lower.contains('master')) return 'Hard';
    if (lower.contains('medium') || lower.contains('moderate')) return 'Medium';
    return 'Easy';
  }

  static String _normalizeCategory(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    for (final cat in AppConstants.foodCategories) {
      if (cat != 'All' && cat.toLowerCase() == lower) {
        return cat;
      }
    }
    return 'Dinner';
  }

  static String _selectImageForRecipe(String name, String category) {
    final lower = name.toLowerCase();
    if (lower.contains('salmon') || lower.contains('fish')) {
      return 'assets/images/tuscan_salmon.jpg';
    }
    if (lower.contains('ramen') ||
        lower.contains('noodle') ||
        lower.contains('soup')) {
      return 'assets/images/miso_ramen.jpg';
    }
    if (lower.contains('toast') ||
        lower.contains('egg') ||
        lower.contains('avocado') ||
        category == 'Breakfast') {
      return 'assets/images/avocado_toast.jpg';
    }
    return 'assets/images/garlic_chicken.jpg';
  }
}
