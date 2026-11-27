import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/errors/app_exception.dart';
import '../models/recipe.dart';
import 'firebase_service.dart';

/// Generates structured JSON recipes using Gemini via Firebase AI Logic (`firebase_ai`).
class GeminiService {
  GeminiService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  GenerativeModel? _createModel() {
    if (!FirebaseService.isInitialized) return null;

    final recipeSchema = Schema.object(
      properties: {
        'recipeName': Schema.string(
          description: 'Appetizing, concise title for the recipe.',
        ),
        'description': Schema.string(
          description: 'Two-sentence appetizing summary of the dish.',
        ),
        'category': Schema.string(
          description: 'One of: Breakfast, Lunch, Dinner, Desserts, Snacks.',
        ),
        'preparationTime': Schema.integer(
          description: 'Realistic preparation time in minutes.',
        ),
        'cookingTime': Schema.integer(
          description: 'Realistic active cooking time in minutes.',
        ),
        'totalTime': Schema.integer(
          description: 'Total time in minutes (preparationTime + cookingTime).',
        ),
        'difficulty': Schema.string(
          description: 'One of: Easy, Medium, Hard.',
        ),
        'servings': Schema.integer(
          description: 'Number of servings.',
        ),
        'dietaryLabels': Schema.array(
          items: Schema.string(),
          description: 'Applicable dietary tags such as Vegetarian, Gluten-Free.',
        ),
        'ingredients': Schema.array(
          items: Schema.object(
            properties: {
              'name': Schema.string(),
              'quantity': Schema.string(),
              'unit': Schema.string(),
              'isAdditional': Schema.boolean(
                description:
                    'True if this ingredient was not in the user provided list.',
              ),
            },
          ),
        ),
        'instructions': Schema.array(
          items: Schema.string(),
          description: 'Clear, ordered step-by-step cooking instructions.',
        ),
      },
    );

    return FirebaseAI.googleAI().generativeModel(
      model: AppConstants.geminiModelName,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: recipeSchema,
        thinkingConfig: ThinkingConfig.withThinkingLevel(ThinkingLevel.low),
      ),
    );
  }

  /// Generates a [Recipe] from user-supplied ingredients and preferences.
  Future<Recipe> generateRecipe({
    required List<String> ingredients,
    required int servings,
    String dietaryPreference = 'None',
    List<String> excludedIngredients = const [],
  }) async {
    if (ingredients.isEmpty) {
      throw const AiGenerationException(
        'Add at least one ingredient before generating a recipe.',
        code: 'empty-ingredients',
        isRetryable: false,
      );
    }

    final model = _createModel();
    if (model == null) {
      throw const AiGenerationException(
        'Firebase AI is not configured yet. Run "flutterfire configure" and enable Firebase AI Logic in the Firebase Console.',
        code: 'firebase-not-configured',
        isRetryable: false,
      );
    }

    final prompt = _buildPrompt(
      ingredients: ingredients,
      servings: servings,
      dietaryPreference: dietaryPreference,
      excludedIngredients: excludedIngredients,
    );

    try {
      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(AppConstants.aiRequestTimeout);

      final rawText = response.text?.trim() ?? '';
      if (rawText.isEmpty) {
        throw const AiGenerationException(
          'Gemini returned an empty response. Please try again.',
          code: 'empty-response',
        );
      }

      return parseRecipeResponse(rawText);
    } on TimeoutException catch (e) {
      _logFailure(
        exceptionType: e.runtimeType.toString(),
        category: 'Timeout',
        originalMessage:
            'Timed out after ${AppConstants.aiRequestTimeout.inSeconds}s for model ${AppConstants.geminiModelName}',
      );
      throw const AiGenerationException(
        'Recipe generation timed out after 60 seconds. Please check your internet connection and try again.',
        code: 'timeout',
      );
    } on SocketException catch (e) {
      _logFailure(
        exceptionType: e.runtimeType.toString(),
        category: 'Network error',
        originalMessage: e.osError?.message ?? e.message,
      );
      throw const NetworkException();
    } on FirebaseAIException catch (e) {
      throw mapFirebaseAIException(e);
    } on FirebaseException catch (e) {
      final statusCode = _extractHttpStatusCode(e.message ?? e.code);
      final category = _classifyCategory(
        statusCode: statusCode,
        message: '${e.code} ${e.message ?? ''}',
      );
      _logFailure(
        exceptionType: e.runtimeType.toString(),
        statusCode: statusCode,
        category: category,
        originalMessage: '(${e.code}) ${e.message ?? ''}',
      );
      if (e.code == 'permission-denied' ||
          e.code == 'unauthenticated' ||
          statusCode == 403) {
        throw const AiGenerationException(
          'App Check or Firebase permission denied. Ensure you are signed in and your Android App Check debug token is registered.',
          code: 'permission-denied',
        );
      }
      throw AiGenerationException(
        'Firebase error (${e.code}): ${e.message ?? 'Please try again.'}',
        code: e.code,
      );
    } on AppException {
      rethrow;
    } catch (e) {
      final message = e.toString();
      final statusCode = _extractHttpStatusCode(message);
      final category = _classifyCategory(
        statusCode: statusCode,
        message: message,
      );
      _logFailure(
        exceptionType: e.runtimeType.toString(),
        statusCode: statusCode,
        category: category,
        originalMessage: message,
      );
      if (category == 'Network error') {
        throw const NetworkException();
      }
      throw const AiGenerationException(
        'An unexpected error occurred while generating the recipe. Please try again.',
        code: 'unknown-ai-error',
      );
    }
  }

  /// Maps a [FirebaseAIException] into a specific [AiGenerationException] and logs diagnostics.
  @visibleForTesting
  AiGenerationException mapFirebaseAIException(FirebaseAIException e) {
    final statusCode = _extractHttpStatusCode(e.message);
    final category = _classifyCategory(
      statusCode: statusCode,
      message: e.message,
      exception: e,
    );

    _logFailure(
      exceptionType: e.runtimeType.toString(),
      statusCode: statusCode,
      category: category,
      originalMessage: e.message,
    );

    if (e is InvalidApiKey) {
      return const AiGenerationException(
        'Invalid Firebase API configuration. Verify your Firebase project setup.',
        code: 'invalid-api-key',
        isRetryable: false,
      );
    }

    if (e is ServiceApiNotEnabled) {
      return const AiGenerationException(
        'Firebase AI Logic API is not enabled for this project. Enable it in the Firebase Console.',
        code: 'api-not-enabled',
        isRetryable: false,
      );
    }

    if (e is UnsupportedUserLocation) {
      return const AiGenerationException(
        'Gemini API is not available in your current region.',
        code: 'unsupported-location',
        isRetryable: false,
      );
    }

    final lower = e.message.toLowerCase();

    if (e is QuotaExceeded || statusCode == 429 || lower.contains('resource_exhausted')) {
      final isZeroQuotaOrBilling = lower.contains('limit: 0') ||
          lower.contains('free_tier') ||
          lower.contains('billing') ||
          lower.contains('plan');

      if (isZeroQuotaOrBilling) {
        return const AiGenerationException(
          'Gemini quota is 0 or billing/tier access is required for gemini-3.8-flash. Check Firebase Console -> AI Logic / Google Cloud quotas.',
          code: 'quota-zero-or-billing',
          isRetryable: false,
        );
      }

      return const AiGenerationException(
        'AI rate limit or quota reached (HTTP 429). Please wait a moment and try again.',
        code: 'rate-limit',
      );
    }

    if (statusCode == 403 ||
        lower.contains('permission') ||
        lower.contains('app check') ||
        lower.contains('unauthorized') ||
        lower.contains('forbidden')) {
      return const AiGenerationException(
        'App Check or permission denied (HTTP 403). Verify Firebase AI Logic is enabled and your Android App Check debug token is registered.',
        code: 'permission-denied',
      );
    }

    if (statusCode == 400 ||
        statusCode == 404 ||
        lower.contains('invalid_argument') ||
        lower.contains('not found') ||
        lower.contains('not supported') ||
        lower.contains('model')) {
      return AiGenerationException(
        'Invalid model or request configuration: ${e.message}',
        code: 'invalid-request',
        isRetryable: false,
      );
    }

    if (category == 'Network error') {
      return const AiGenerationException(
        'Network error while contacting Gemini. Check your internet connection and try again.',
        code: 'network-error',
      );
    }

    return AiGenerationException(
      'AI service error: ${e.message}',
      code: 'firebase-ai-error',
    );
  }

  int? _extractHttpStatusCode(String text) {
    final match = RegExp(r'\b(400|401|403|404|429|500|502|503|504)\b').firstMatch(text);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  String _classifyCategory({
    int? statusCode,
    required String message,
    FirebaseAIException? exception,
  }) {
    final lower = message.toLowerCase();
    if (statusCode == 429 ||
        exception is QuotaExceeded ||
        lower.contains('resource_exhausted') ||
        lower.contains('quota')) {
      return '429 Rate Limit / Quota';
    }
    if (statusCode == 403 ||
        exception is ServiceApiNotEnabled ||
        lower.contains('permission') ||
        lower.contains('app check') ||
        lower.contains('forbidden')) {
      return '403 Permission / App Check';
    }
    if (statusCode == 400 ||
        statusCode == 404 ||
        lower.contains('invalid_argument') ||
        lower.contains('not found')) {
      return '400 Invalid Request / Model';
    }
    if (lower.contains('socket') ||
        lower.contains('network') ||
        lower.contains('host lookup') ||
        lower.contains('connection')) {
      return 'Network error';
    }
    return 'Other';
  }

  void _logFailure({
    required String exceptionType,
    int? statusCode,
    required String category,
    required String originalMessage,
  }) {
    final sanitized = _sanitizeLogMessage(originalMessage);
    debugPrint(
      '[GeminiService] Recipe generation failed | '
      'type=$exceptionType | '
      'httpStatus=${statusCode ?? 'unavailable'} | '
      'category=$category | '
      'message=$sanitized',
    );
  }

  String _sanitizeLogMessage(String raw) {
    // Redact anything resembling an API key or bearer/App Check token.
    return raw
        .replaceAll(RegExp(r'AIza[0-9A-Za-z_-]{20,}'), '[REDACTED_KEY]')
        .replaceAll(RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*'), 'Bearer [REDACTED]');
  }

  /// Parses raw JSON text from Gemini into a validated [Recipe].
  Recipe parseRecipeResponse(String rawText) {
    try {
      final cleaned = _stripMarkdownFences(rawText);
      final decoded = jsonDecode(cleaned);
      if (decoded is! Map<String, dynamic>) {
        throw const AiGenerationException(
          'AI response was not a valid recipe object. Please try again.',
          code: 'invalid-json-structure',
        );
      }
      return Recipe.fromAiJson(decoded, generatedId: _uuid.v4());
    } on FormatException {
      throw const AiGenerationException(
        'AI returned malformed JSON. Please try generating again.',
        code: 'invalid-json',
      );
    }
  }

  String _stripMarkdownFences(String text) {
    var result = text.trim();
    if (result.startsWith('```json')) {
      result = result.substring(7);
    } else if (result.startsWith('```')) {
      result = result.substring(3);
    }
    if (result.endsWith('```')) {
      result = result.substring(0, result.length - 3);
    }
    return result.trim();
  }

  String _buildPrompt({
    required List<String> ingredients,
    required int servings,
    required String dietaryPreference,
    required List<String> excludedIngredients,
  }) {
    final buffer = StringBuffer()
      ..writeln('You are SmartCook, an expert culinary chef.')
      ..writeln(
        'Create one practical, delicious recipe that prioritizes the user\'s available ingredients.',
      )
      ..writeln('Available ingredients: ${ingredients.join(', ')}.')
      ..writeln('Target servings: $servings.');

    if (dietaryPreference.isNotEmpty && dietaryPreference != 'None') {
      buffer.writeln('Dietary preference: $dietaryPreference.');
    }

    if (excludedIngredients.isNotEmpty) {
      buffer.writeln(
        'Strictly exclude these ingredients: ${excludedIngredients.join(', ')}.',
      );
    }

    buffer
      ..writeln('Rules:')
      ..writeln(
        '- Prioritize the provided ingredients and mark any extra pantry items with "isAdditional": true.',
      )
      ..writeln('- Use practical household measurements (cups, tbsp, g, pieces).')
      ..writeln('- Provide realistic prep and cooking times in minutes.')
      ..writeln('- Provide clear, numbered-free step-by-step instructions.')
      ..writeln('- Return ONLY valid JSON matching the requested schema.');

    return buffer.toString();
  }
}
