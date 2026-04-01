import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  group('ShaderUniformBindings.fromNamesByType', () {
    test('builds explicit indices in declaration order', () {
      final bindings = ShaderUniformBindings.fromNamesByType({
        SupportedUniformTypes.float: ['iTime', 'iResolutionX', 'iResolutionY'],
        SupportedUniformTypes.sampler2D: ['background', 'overlay'],
      });

      expect(
        bindings.floatBindings,
        const [
          UniformBinding(name: 'iTime', index: 0),
          UniformBinding(name: 'iResolutionX', index: 1),
          UniformBinding(name: 'iResolutionY', index: 2),
        ],
      );
      expect(
        bindings.sampler2DBindings,
        const [
          UniformBinding(name: 'background', index: 0),
          UniformBinding(name: 'overlay', index: 1),
        ],
      );
    });

    test('accepts Flutter runtime sampler type key', () {
      final bindings = ShaderUniformBindings.fromNamesByType({
        SupportedUniformTypes.flutterSampler2D: ['texture0', 'texture1'],
      });

      expect(bindings.floatBindings, isEmpty);
      expect(
        bindings.sampler2DBindings,
        const [
          UniformBinding(name: 'texture0', index: 0),
          UniformBinding(name: 'texture1', index: 1),
        ],
      );
    });

    test('prefers explicit sampler2D list when both sampler keys are present', () {
      final bindings = ShaderUniformBindings.fromNamesByType({
        SupportedUniformTypes.sampler2D: ['samplerPreferred'],
        SupportedUniformTypes.flutterSampler2D: ['samplerIgnored'],
      });

      expect(
        bindings.sampler2DBindings,
        const [UniformBinding(name: 'samplerPreferred', index: 0)],
      );
    });
  });

  group('ShaderUniformBindings.toNamesByType', () {
    test('round-trips names by type preserving order', () {
      const original = ShaderUniformBindings(
        floatBindings: [
          UniformBinding(name: 'iTime', index: 0),
          UniformBinding(name: 'iMouseX', index: 1),
        ],
        sampler2DBindings: [
          UniformBinding(name: 'background', index: 0),
        ],
      );

      final namesByType = original.toNamesByType();

      expect(namesByType[SupportedUniformTypes.float], ['iTime', 'iMouseX']);
      expect(namesByType[SupportedUniformTypes.sampler2D], ['background']);
    });
  });
}
