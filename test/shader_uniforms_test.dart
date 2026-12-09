import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  group('ShaderUniforms', () {
    test('has empty defaults', () {
      const uniforms = ShaderUniforms();
      expect(uniforms.floats, isEmpty);
      expect(uniforms.sampler2Ds, isEmpty);
      expect(uniforms.version, 0);
    });

    test('copyWith overrides only the given fields', () {
      const base = ShaderUniforms(floats: {'a': 1}, version: 3);
      final copy = base.copyWith(version: 4);
      expect(copy.floats, {'a': 1});
      expect(copy.version, 4);
      expect(base.version, 3);
    });
  });

  group('ShaderUniformsBuilder extension helpers', () {
    test('addFloats adds the value of each UniformValue', () {
      final builder = ShaderUniformsBuilder().addFloats({
        'x': const UniformValue(defaultValue: 1, min: 0, max: 5, value: 2),
      });
      expect(builder.build().floats['x'], 2);
    });

    test('addFloatValues and empty maps', () {
      final builder = ShaderUniformsBuilder()
        ..addFloatValues({'a': 1, 'b': 2})
        ..addFloatValues(const {})
        ..addFloats(const {});
      expect(builder.build().floats, {'a': 1, 'b': 2});
    });

    test('mergeFromUniforms copies floats', () {
      final builder = ShaderUniformsBuilder().mergeFromUniforms(
        const ShaderUniforms(floats: {'t': 9}),
      );
      expect(builder.build().floats['t'], 9);
    });
  });
}
