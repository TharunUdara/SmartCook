/// Validation helpers for ingredients, emails, and passwords.
abstract final class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Normalizes an ingredient string (trims whitespace, collapses spaces).
  static String normalizeIngredient(String raw) {
    return raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Validates a candidate ingredient against empty, length, and duplicate checks.
  /// Returns `null` if valid, or a user-facing error message if invalid.
  static String? validateIngredient(
    String raw, {
    required List<String> existingIngredients,
  }) {
    final cleaned = normalizeIngredient(raw);
    if (cleaned.isEmpty) {
      return 'Please enter an ingredient name.';
    }
    if (cleaned.length < 2) {
      return 'Ingredient name is too short.';
    }
    if (cleaned.length > 40) {
      return 'Ingredient name must be 40 characters or fewer.';
    }
    if (!RegExp(r'^[a-zA-Z0-9\s\-&,/]+$').hasMatch(cleaned)) {
      return 'Use only letters, numbers, and basic punctuation.';
    }
    final isDuplicate = existingIngredients.any(
      (item) => item.toLowerCase() == cleaned.toLowerCase(),
    );
    if (isDuplicate) {
      return '"$cleaned" is already in your list.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required.';
    if (!_emailRegex.hasMatch(email)) return 'Enter a valid email address.';
    return null;
  }

  static String? validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password is required.';
    if (password.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  static String? validateDisplayName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Name is required.';
    if (name.length < 2) return 'Name must be at least 2 characters.';
    return null;
  }
}
