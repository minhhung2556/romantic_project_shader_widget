import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  group('ShaderUniformNames', () {
    test('defaults match CommonUniformNames', () {
      const names = ShaderUniformNames();
      expect(names.isDefault, isTrue);
      expect(names.time, CommonUniformNames.iTime);
      expect(names.mouseY, CommonUniformNames.iMouseY);
      expect(names.viewportScale, CommonUniformNames.viewportScale);
    });

    test('rename returns the same map when names are default', () {
      final floats = {'iTime': 1.0};
      expect(
        identical(const ShaderUniformNames().rename(floats), floats),
        isTrue,
      );
    });

    test('rename replaces only built-in names', () {
      const names = ShaderUniformNames(time: 'uTime', mouseX: 'uMouseX');
      final renamed = names.rename({
        'iTime': 2.0,
        'iMouseX': 3.0,
        'iMouseY': 4.0,
        'custom': 5.0,
      });
      expect(renamed, {
        'uTime': 2.0,
        'uMouseX': 3.0,
        'iMouseY': 4.0,
        'custom': 5.0,
      });
    });

    test('equality and copyWith', () {
      const a = ShaderUniformNames(time: 'uTime');
      expect(a, const ShaderUniformNames(time: 'uTime'));
      expect(a.hashCode, const ShaderUniformNames(time: 'uTime').hashCode);
      expect(a.copyWith(mouseY: 'uMouseY').mouseY, 'uMouseY');
      expect(a.copyWith(mouseY: 'uMouseY').time, 'uTime');
      expect(a.isDefault, isFalse);
    });
  });

  group('AdaptivePerformanceConfig', () {
    test('defaults match the previous hard-coded values', () {
      const config = AdaptivePerformanceConfig();
      expect(config.frameBudget, const Duration(milliseconds: 16));
      expect(config.minRenderScale, 0.5);
      expect(config.adjustmentInterval, const Duration(milliseconds: 500));
      expect(config.downStep, 0.1);
      expect(config.upStep, 0.05);
      expect(config.downThreshold, 1.1);
      expect(config.upThreshold, 0.75);
    });

    test('equality and copyWith', () {
      const a = AdaptivePerformanceConfig(downStep: 0.2);
      expect(a, const AdaptivePerformanceConfig(downStep: 0.2));
      expect(a.copyWith(upStep: 0.01).upStep, 0.01);
      expect(a.copyWith(upStep: 0.01).downStep, 0.2);
      expect(a == const AdaptivePerformanceConfig(), isFalse);
    });
  });
}
