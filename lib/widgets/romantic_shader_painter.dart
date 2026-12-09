import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/shader_uniforms.dart';

/// Paints a [ui.FragmentShader] using explicit float and sampler bindings.
///
/// Missing uniform values are reported once in debug mode and the painter falls
/// back to [fallbackColor] if painting throws.
class RomanticShaderPainter extends CustomPainter {
  static final Set<String> _reportedMissingUniforms = <String>{};

  final Color fallbackColor;
  final ui.FragmentShader shader;
  final ShaderUniforms uniformValues;
  final ShaderUniformBindings uniformBindings;

  const RomanticShaderPainter({
    required this.shader,
    required this.uniformValues,
    required this.fallbackColor,
    required this.uniformBindings,
  });

  /// Applies uniform values and draws the shader over the full canvas bounds.
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    try {
      for (final binding in uniformBindings.floatBindings) {
        final name = binding.name;
        final index = binding.index;
        final value = uniformValues.floats[name];

        if (value != null) {
          shader.setFloat(index, _resolveFloatValue(name, value));
        } else {
          _reportMissingUniformOnce('float', name, index);
        }
      }

      for (final binding in uniformBindings.sampler2DBindings) {
        final name = binding.name;
        final index = binding.index;
        final value = uniformValues.sampler2Ds[name];
        if (value != null) {
          shader.setImageSampler(index, value);
        } else {
          _reportMissingUniformOnce('sampler2D', name, index);
        }
      }

      canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'romantic_shader_widget',
          context: ErrorDescription('while painting RomanticShaderPainter'),
          informationCollector: () => <DiagnosticsNode>[
            DiagnosticsProperty<Size>('size', size),
          ],
        ),
      );

      final paint = Paint()..color = fallbackColor;
      canvas.drawRect(Offset.zero & size, paint);
    }
  }

  /// Repaints when shader, fallback color, bindings, or uniform version changes.
  @override
  bool shouldRepaint(RomanticShaderPainter oldDelegate) {
    return oldDelegate.fallbackColor != fallbackColor ||
        oldDelegate.shader != shader ||
        oldDelegate.uniformValues.version != uniformValues.version ||
        oldDelegate.uniformBindings != uniformBindings;
  }

  void _reportMissingUniformOnce(String type, String name, int index) {
    if (!kDebugMode) {
      return;
    }
    final key = '$type:$name:$index';
    if (_reportedMissingUniforms.add(key)) {
      debugPrint(
          'RomanticShaderPainter: Missing uniform $type value for binding: $name at index $index');
    }
  }

  double _resolveFloatValue(String name, double value) {
    if (name == CommonUniformNames.iMouseY) {
      final resolutionY = uniformValues.floats[CommonUniformNames.iResolutionY];
      if (resolutionY != null) {
        return resolutionY - value;
      }
    }
    return value;
  }
}
