import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  group('parseShaderUniforms', () {
    test('parses float and sampler2D bindings with explicit indices', () {
      const shader = '''
uniform float iTime;
uniform sampler2D backgroundTexture;
uniform float iResolutionX;
uniform sampler2D overlayTexture;
''';

      final bindings = parseShaderUniforms(shader);

      expect(bindings.floatBindings.length, 2);
      expect(
        bindings.floatBindings[0],
        const UniformBinding(name: 'iTime', index: 0),
      );
      expect(
        bindings.floatBindings[1],
        const UniformBinding(name: 'iResolutionX', index: 1),
      );

      expect(bindings.sampler2DBindings.length, 2);
      expect(
        bindings.sampler2DBindings[0],
        const UniformBinding(name: 'backgroundTexture', index: 0),
      );
      expect(
        bindings.sampler2DBindings[1],
        const UniformBinding(name: 'overlayTexture', index: 1),
      );
    });

    test('returns empty bindings when no supported uniforms exist', () {
      const shader = '''
vec4 main(vec2 fragCoord) {
  return vec4(0.0);
}
''';

      final bindings = parseShaderUniforms(shader);

      expect(bindings.floatBindings, isEmpty);
      expect(bindings.sampler2DBindings, isEmpty);
    });

    test('parses Flutter-compiled shader JSON uniform metadata', () {
      const shader = '''
{
  "format_version": 1,
  "sksl": {
    "uniforms": [
      {"name": "iTime", "type": 10},
      {"name": "iResolutionX", "type": 10},
      {"name": "iChannel0", "type": 12}
    ]
  }
}
''';

      final bindings = parseShaderUniforms(shader);

      expect(bindings.floatBindings, [
        const UniformBinding(name: 'iTime', index: 0),
        const UniformBinding(name: 'iResolutionX', index: 1),
      ]);
      expect(bindings.sampler2DBindings, [
        const UniformBinding(name: 'iChannel0', index: 0),
      ]);
    });

    test('throws format exception on empty shader source', () {
      expect(() => parseShaderUniforms(''), throwsA(isA<FormatException>()));
    });

    test('uses properties json order to assign float/sampler indices', () {
      const shader = '''
uniform float iTime;
uniform float iFrameRate;
uniform sampler2D iChannel0;
uniform sampler2D iChannel3;
''';

      final bindings = parseShaderUniforms(
        shader,
        propertiesJson: {
          'iFrameRate': {'defaultValue': 1.0, 'min': 0.0, 'max': 4.0},
          'iTime': {'defaultValue': 0.0, 'min': 0.0, 'max': 100.0},
          'iChannel3': {'type': 'sampler2D'},
          'iChannel0': {'type': 'sampler2D'},
        },
      );

      expect(bindings.floatBindings, [
        const UniformBinding(name: 'iTime', index: 1),
        const UniformBinding(name: 'iFrameRate', index: 0),
      ]);
      expect(bindings.sampler2DBindings, [
        const UniformBinding(name: 'iChannel0', index: 1),
        const UniformBinding(name: 'iChannel3', index: 0),
      ]);
    });
  });
}
