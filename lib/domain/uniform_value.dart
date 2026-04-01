/// Configurable float uniform value with range constraints.
///
/// This model is typically serialized in JSON and used to drive UI controls.
class UniformValue {
  /// Suggested initial value for a control surface.
  final double defaultValue;

  /// Minimum allowed value (inclusive).
  final double min;

  /// Maximum allowed value (inclusive).
  final double max;

  /// Current runtime value.
  final double value;

//<editor-fold desc="Data Methods">
  const UniformValue({
    required this.defaultValue,
    required this.min,
    required this.max,
    required this.value,
  })  : assert(min <= max, 'min must be less than or equal to max'),
        assert(defaultValue >= min && defaultValue <= max,
            'defaultValue must be between min and max'),
        assert(value >= min && value <= max, 'value must be between min and max');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UniformValue &&
          runtimeType == other.runtimeType &&
          defaultValue == other.defaultValue &&
          min == other.min &&
          max == other.max &&
          value == other.value);

  @override
  int get hashCode => defaultValue.hashCode ^ min.hashCode ^ max.hashCode ^ value.hashCode;

  @override
  String toString() {
    return 'UniformValue{\ndefaultValue: $defaultValue,\nmin: $min,\nmax: $max,\nvalue: $value,\n}';
  }

  /// Returns a validated copy with selective overrides.
  UniformValue copyWith({
    double? defaultValue,
    double? min,
    double? max,
    double? value,
  }) {
    return UniformValue(
      defaultValue: defaultValue ?? this.defaultValue,
      min: min ?? this.min,
      max: max ?? this.max,
      value: value ?? this.value,
    );
  }

  /// Converts this value object into a JSON-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'defaultValue': defaultValue,
      'min': min,
      'max': max,
      'value': value,
    };
  }

  /// Parses a [UniformValue] from a loosely typed map.
  ///
  /// Missing keys use defaults:
  /// - min: `0.0`
  /// - max: `1.0`
  /// - defaultValue: `0.0`
  /// - value: `defaultValue`
  ///
  /// Throws [FormatException] when types are invalid or constraints fail.
  factory UniformValue.fromMap(Map<String, dynamic> map) {
    try {
      double toDouble(dynamic input, String key, double fallback) {
        if (input == null) return fallback;
        if (input is num) return input.toDouble();
        throw FormatException('UniformValue.$key must be a number, got ${input.runtimeType}');
      }

      final min = toDouble(map['min'], 'min', 0.0);
      final max = toDouble(map['max'], 'max', 1.0);
      final defaultValue = toDouble(map['defaultValue'], 'defaultValue', 0.0);
      final value = toDouble(
        map['value'],
        'value',
        defaultValue,
      );

      if (min > max) {
        throw FormatException('UniformValue min must be <= max (min=$min, max=$max)');
      }
      if (defaultValue < min || defaultValue > max) {
        throw FormatException(
          'UniformValue defaultValue must be within range [$min, $max], got $defaultValue',
        );
      }
      if (value < min || value > max) {
        throw FormatException(
          'UniformValue value must be within range [$min, $max], got $value',
        );
      }

      return UniformValue(
      defaultValue: defaultValue,
      min: min,
      max: max,
      value: value,
      );
    } catch (e) {
      throw FormatException('Invalid UniformValue data: $e');
    }
  }

//</editor-fold>
}
