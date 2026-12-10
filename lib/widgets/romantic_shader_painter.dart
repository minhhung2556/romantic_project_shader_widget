import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/shader_uniform_names.dart';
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

  /// When set, the shader is rasterized into an offscreen image of this size
  /// (in pixels) and the image is scaled up to the paint size.
  ///
  /// Unlike scaling a widget, this reduces the number of pixels the GPU has to
  /// shade, which is what makes heavy shaders run faster.
  final Size? offscreenSize;

  /// Sampling quality used when the offscreen image is scaled to the paint
  /// size. Ignored when [offscreenSize] is `null`.
  final FilterQuality filterQuality;

  /// Names of the built-in uniforms, used to flip the pointer Y axis.
  final ShaderUniformNames uniformNames;

  /// When `true`, a binding without a value is an error: it is reported
  /// through [FlutterError.reportError] and [fallbackColor] is painted.
  /// When `false`, it is only reported once in debug mode.
  final bool strictUniforms;

  const RomanticShaderPainter({
    required this.shader,
    required this.uniformValues,
    required this.fallbackColor,
    required this.uniformBindings,
    this.offscreenSize,
    this.filterQuality = FilterQuality.low,
    this.uniformNames = const ShaderUniformNames(),
    this.strictUniforms = false,
  });

  /// Applies uniform values and draws the shader over the full canvas bounds.
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final target = offscreenSize;
    if (target == null || target.isEmpty) {
      _paintShader(canvas, size);
      return;
    }

    final width = target.width.round().clamp(1, 16384);
    final height = target.height.round().clamp(1, 16384);
    final pixelSize = Size(width.toDouble(), height.toDouble());
    final recorder = ui.PictureRecorder();
    _paintShader(Canvas(recorder), pixelSize);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    canvas.drawImageRect(
      image,
      Offset.zero & pixelSize,
      Offset.zero & size,
      Paint()..filterQuality = filterQuality,
    );
    image.dispose();
  }

  void _paintShader(Canvas canvas, Size size) {
    try {
      for (final binding in uniformBindings.floatBindings) {
        final name = binding.name;
        final index = binding.index;
        final value = uniformValues.floats[name];

        if (value != null) {
          shader.setFloat(index, _resolveFloatValue(name, value));
        } else if (strictUniforms) {
          throw StateError('Missing float uniform value for "$name"');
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
        } else if (strictUniforms) {
          throw StateError('Missing sampler2D uniform value for "$name"');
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
        oldDelegate.offscreenSize != offscreenSize ||
        oldDelegate.filterQuality != filterQuality ||
        oldDelegate.uniformNames != uniformNames ||
        oldDelegate.strictUniforms != strictUniforms ||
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
        'RomanticShaderPainter: Missing uniform $type value for binding: $name at index $index',
      );
    }
  }

  double _resolveFloatValue(String name, double value) {
    if (name == uniformNames.mouseY) {
      final resolutionY = uniformValues.floats[uniformNames.resolutionY];
      if (resolutionY != null) {
        return resolutionY - value;
      }
    }
    return value;
  }
}
