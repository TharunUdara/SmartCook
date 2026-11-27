/// Represents a single recipe ingredient with quantity, unit, and pantry status.
class Ingredient {
  const Ingredient({
    required this.name,
    required this.quantity,
    this.unit = '',
    this.isAdditional = false,
  });

  final String name;
  final String quantity;
  final String unit;

  /// True when the ingredient was not in the user's input list and is suggested as an extra.
  final bool isAdditional;

  /// Returns a formatted quantity string scaled from [baseServings] to [targetServings].
  String formattedQuantity({
    required int baseServings,
    required int targetServings,
  }) {
    if (baseServings <= 0 || targetServings <= 0 || baseServings == targetServings) {
      return _joinQuantityAndUnit(quantity, unit);
    }

    final parsed = _tryParseQuantity(quantity);
    if (parsed == null) {
      return _joinQuantityAndUnit(quantity, unit);
    }

    final scaled = parsed * (targetServings / baseServings);
    final formatted = _formatNumber(scaled);
    return _joinQuantityAndUnit(formatted, unit);
  }

  static String _joinQuantityAndUnit(String qty, String unit) {
    final trimmedQty = qty.trim();
    final trimmedUnit = unit.trim();
    if (trimmedQty.isEmpty) return trimmedUnit;
    if (trimmedUnit.isEmpty) return trimmedQty;
    return '$trimmedQty $trimmedUnit';
  }

  static double? _tryParseQuantity(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final direct = double.tryParse(trimmed);
    if (direct != null) return direct;

    // Support simple fractions like "1/2" or "1 1/2".
    final mixedMatch = RegExp(r'^(\d+)\s+(\d+)/(\d+)$').firstMatch(trimmed);
    if (mixedMatch != null) {
      final whole = double.parse(mixedMatch.group(1)!);
      final num = double.parse(mixedMatch.group(2)!);
      final den = double.parse(mixedMatch.group(3)!);
      if (den != 0) return whole + (num / den);
    }

    final fracMatch = RegExp(r'^(\d+)/(\d+)$').firstMatch(trimmed);
    if (fracMatch != null) {
      final num = double.parse(fracMatch.group(1)!);
      final den = double.parse(fracMatch.group(2)!);
      if (den != 0) return num / den;
    }
    return null;
  }

  static String _formatNumber(double value) {
    if ((value - value.roundToDouble()).abs() < 0.05) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  }

  factory Ingredient.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString().trim();
    final quantity = (json['quantity'] ?? '').toString().trim();
    final unit = (json['unit'] ?? '').toString().trim();
    final isAdditional = json['isAdditional'] == true;

    return Ingredient(
      name: name,
      quantity: quantity.isEmpty ? 'to taste' : quantity,
      unit: unit,
      isAdditional: isAdditional,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'unit': unit,
      'isAdditional': isAdditional,
    };
  }
}
