import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  group('UniformValue.fromMap', () {
    test('accepts int and double numeric values', () {
      final value = UniformValue.fromMap({
        'defaultValue': 1,
        'min': 0,
        'max': 10.5,
        'value': 3,
      });

      expect(value.defaultValue, 1.0);
      expect(value.min, 0.0);
      expect(value.max, 10.5);
      expect(value.value, 3.0);
    });

    test('uses default fallback values when keys are missing', () {
      final value = UniformValue.fromMap({});

      expect(value.defaultValue, 0.0);
      expect(value.min, 0.0);
      expect(value.max, 1.0);
      expect(value.value, 0.0);
    });

    test('throws format exception for invalid range', () {
      expect(
        () => UniformValue.fromMap({
          'defaultValue': 0,
          'min': 2,
          'max': 1,
          'value': 1,
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('throws format exception for non numeric field', () {
      expect(
        () => UniformValue.fromMap({
          'defaultValue': 'bad',
          'min': 0,
          'max': 1,
          'value': 0,
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
