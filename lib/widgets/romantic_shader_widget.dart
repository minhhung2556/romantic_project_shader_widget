import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/index.dart';
import '../utils/shader_utils.dart';
import 'frame_gate.dart';
import 'romantic_shader_painter.dart';
import 'shader_uniforms_builder.dart';

/// Renders a fragment shader asset with optional gesture-driven uniforms.
///
/// This widget manages shader loading, runtime uniform updates, optional
/// animation ticking, and adaptive render scaling.
class RomanticShaderWidget extends StatefulWidget {
  /// Path to a compiled Flutter shader asset (`.frag`).
  final String shaderAssetPath;

  /// Custom uniforms to pass to the shader
  final ShaderUniforms uniforms;

  /// Child widget to render on top of the shader
  final Widget? child;

  /// Background color if shader fails to load
  final Color fallbackColor;

  /// Enable gesture controls (pan, zoom, mouse tracking)
  final bool enableGestureControls;

  /// Callback for when gesture state changes (optional)
  ///
  /// Arguments are passed in this order:
  /// `mouseX`, `mouseY`, `cameraOffsetX`, `cameraOffsetY`, `viewportScale`.
  final Function(
    double mouseX,
    double mouseY,
    double cameraOffsetX,
    double cameraOffsetY,
    double viewportScale,
  )?
  onGestureUpdate;

  final double mouseSensitivity;

  /// Shader uniforms that is defined in the shader file.
  /// Indexing is explicit and based on shader binding order.
  final ShaderUniformBindings uniformBindings;

  final Duration animationDuration;

  /// Throttles gesture-driven state commits to reduce repaint pressure.
  final Duration gestureThrottleDuration;

  /// Shader render scale relative to the device's physical pixels.
  ///
  /// Values < 1.0 render the shader into a smaller offscreen image that is
  /// scaled up to fill the widget. The GPU shades fewer pixels, so heavy
  /// shaders run faster at the cost of detail. `iResolution` is the offscreen
  /// size.
  final double renderScale;

  /// Optional frame rate cap for animated shaders.
  ///
  /// When set (for example, 30), the shader repaints at most that many times
  /// per second and iTime advances in discrete frame steps. This reduces GPU
  /// load on high-refresh displays.
  final int? targetFrameRate;

  /// Dynamically adjusts internal render scale based on frame timings.
  final bool enableAdaptivePerformance;

  /// Frame budget used by adaptive performance logic.
  final Duration adaptiveFrameBudget;

  /// Lower bound used by adaptive performance scaling.
  final double adaptiveMinRenderScale;

  /// Minimum interval between adaptive scale adjustments.
  final Duration adaptiveAdjustmentInterval;

  const RomanticShaderWidget({
    super.key,
    required this.shaderAssetPath,
    this.child,
    this.fallbackColor = Colors.transparent,
    this.enableGestureControls = true,
    this.onGestureUpdate,
    this.mouseSensitivity = 0.02, // more sensitive = faster.
    this.uniforms = const ShaderUniforms(),
    required this.uniformBindings,
    this.animationDuration = Duration.zero,
    this.gestureThrottleDuration = const Duration(milliseconds: 16),
    this.renderScale = 1.0,
    this.targetFrameRate,
    this.enableAdaptivePerformance = false,
    this.adaptiveFrameBudget = const Duration(milliseconds: 16),
    this.adaptiveMinRenderScale = 0.5,
    this.adaptiveAdjustmentInterval = const Duration(milliseconds: 500),
  });

  @override
  State<RomanticShaderWidget> createState() => _RomanticShaderWidgetState();
}

class _RomanticShaderWidgetState extends State<RomanticShaderWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late final ShaderUniformsBuilder _uniformsBuilder;
  late final FrameGate _frameGate;
  double _mouseX = 0.0;
  double _mouseY = 0.0;
  double _cameraOffsetX = 0.0;
  double _cameraOffsetY = 0.0;
  double _viewportScale = 1.0;
  Offset? _lastFocalPoint;
  double? _initialViewportScale;
  ui.FragmentShader? _fragmentShader;
  final Stopwatch _shaderTime = Stopwatch();
  final Stopwatch _gestureThrottle = Stopwatch();
  final Stopwatch _adaptiveAdjustmentThrottle = Stopwatch();
  Set<String> _appliedCustomFloatKeys = <String>{};
  Set<String> _appliedCustomTextureKeys = <String>{};
  double _adaptiveRenderScale = 1.0;
  bool _isTimingsCallbackRegistered = false;
  int _shaderLoadToken = 0;

  @override
  void initState() {
    super.initState();
    _uniformsBuilder = ShaderUniformsBuilder();
    _animationController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    _frameGate = FrameGate(_animationController)
      ..targetFrameRate = widget.targetFrameRate;
    _adaptiveRenderScale = _normalizedRenderScale;
    _shaderTime.start();
    _gestureThrottle.start();
    _adaptiveAdjustmentThrottle.start();
    _updateAdaptivePerformanceSubscription();
    _loadShader();
    _checkForAnimation();
  }

  void _checkForAnimation() {
    if (widget.animationDuration > Duration.zero) {
      _animationController.repeat();
    } else {
      _animationController.stop();
      _animationController.value = 0.0;
    }
  }

  @override
  void didUpdateWidget(RomanticShaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.shaderAssetPath != widget.shaderAssetPath ||
        _fragmentShader == null) {
      _loadShader();
    }
    _frameGate.targetFrameRate = widget.targetFrameRate;
    if (oldWidget.animationDuration != widget.animationDuration) {
      _animationController.stop();
      _animationController.duration = widget.animationDuration;
    }

    final adaptiveConfigChanged =
        oldWidget.enableAdaptivePerformance !=
            widget.enableAdaptivePerformance ||
        oldWidget.adaptiveFrameBudget != widget.adaptiveFrameBudget ||
        oldWidget.adaptiveAdjustmentInterval !=
            widget.adaptiveAdjustmentInterval;
    if (adaptiveConfigChanged) {
      _updateAdaptivePerformanceSubscription();
    }

    final scaleConfigChanged =
        oldWidget.renderScale != widget.renderScale ||
        oldWidget.adaptiveMinRenderScale != widget.adaptiveMinRenderScale;
    if (scaleConfigChanged) {
      final nextScale = widget.enableAdaptivePerformance
          ? _adaptiveRenderScale.clamp(
              _normalizedAdaptiveMinRenderScale,
              _normalizedRenderScale,
            )
          : _normalizedRenderScale;
      if (nextScale != _adaptiveRenderScale) {
        _adaptiveRenderScale = nextScale;
      }
    }

    _checkForAnimation();
  }

  @override
  void dispose() {
    _shaderLoadToken++;
    _fragmentShader?.dispose();
    _fragmentShader = null;
    _shaderTime.stop();
    _removeAdaptiveTimingsCallbackIfRegistered();
    _frameGate.dispose();
    _animationController.dispose();
    super.dispose();
  }

  double get _normalizedRenderScale =>
      widget.renderScale.clamp(0.1, 1.0).toDouble();

  double get _normalizedAdaptiveMinRenderScale => widget.adaptiveMinRenderScale
      .clamp(0.1, _normalizedRenderScale)
      .toDouble();

  void _updateAdaptivePerformanceSubscription() {
    _removeAdaptiveTimingsCallbackIfRegistered();

    if (widget.enableAdaptivePerformance) {
      WidgetsBinding.instance.addTimingsCallback(_handleFrameTimings);
      _isTimingsCallbackRegistered = true;
      _adaptiveRenderScale = _adaptiveRenderScale.clamp(
        _normalizedAdaptiveMinRenderScale,
        _normalizedRenderScale,
      );
      return;
    }

    _adaptiveRenderScale = _normalizedRenderScale;
  }

  void _removeAdaptiveTimingsCallbackIfRegistered() {
    if (!_isTimingsCallbackRegistered) {
      return;
    }
    WidgetsBinding.instance.removeTimingsCallback(_handleFrameTimings);
    _isTimingsCallbackRegistered = false;
  }

  void _handleFrameTimings(List<ui.FrameTiming> timings) {
    if (!mounted || !widget.enableAdaptivePerformance || timings.isEmpty) {
      return;
    }

    final adjustmentInterval = widget.adaptiveAdjustmentInterval;
    if (adjustmentInterval > Duration.zero &&
        _adaptiveAdjustmentThrottle.elapsed < adjustmentInterval) {
      return;
    }
    _adaptiveAdjustmentThrottle
      ..reset()
      ..start();

    final budgetMicros = widget.adaptiveFrameBudget.inMicroseconds;
    if (budgetMicros <= 0) {
      return;
    }

    var totalMicros = 0.0;
    for (final timing in timings) {
      totalMicros += timing.totalSpan.inMicroseconds;
    }
    final avgMicros = totalMicros / timings.length;

    final maxScale = _normalizedRenderScale;
    final minScale = _normalizedAdaptiveMinRenderScale;
    var nextScale = _adaptiveRenderScale;

    if (avgMicros > budgetMicros * 1.1) {
      nextScale = (nextScale - 0.1).clamp(minScale, maxScale);
    } else if (avgMicros < budgetMicros * 0.75) {
      nextScale = (nextScale + 0.05).clamp(minScale, maxScale);
    }

    if ((nextScale - _adaptiveRenderScale).abs() > 0.0001) {
      setState(() {
        _adaptiveRenderScale = nextScale;
      });
    }
  }

  void _notifyGestureUpdate() {
    widget.onGestureUpdate?.call(
      _mouseX,
      _mouseY,
      _cameraOffsetX,
      _cameraOffsetY,
      _viewportScale,
    );
  }

  void _handlePointerHover(PointerHoverEvent event) {
    if (!widget.enableGestureControls) return;

    _mouseX = event.localPosition.dx;
    _mouseY = event.localPosition.dy;
    if (_shouldCommitGestureState()) {
      setState(() {});
      _notifyGestureUpdate();
    }
  }

  void _handleScaleStart(ScaleStartDetails details) {
    if (!widget.enableGestureControls) return;
    _lastFocalPoint = details.focalPoint;
    _initialViewportScale = _viewportScale;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    if (!widget.enableGestureControls) return;

    // Only zoom if scale is significantly different from 1.0
    if ((details.scale - 1.0).abs() > 0.01) {
      final initialScale = _initialViewportScale ?? _viewportScale;
      _viewportScale = (initialScale * details.scale).clamp(0.1, 10.0);
    }

    // Always pan
    if (_lastFocalPoint != null) {
      final delta = details.focalPoint - _lastFocalPoint!;
      final panSensitivity = widget.mouseSensitivity.clamp(0.0001, 1.0);
      _cameraOffsetX -= delta.dx * panSensitivity;
      _cameraOffsetY -= delta.dy * panSensitivity;
    }

    _mouseX = details.localFocalPoint.dx;
    _mouseY = details.localFocalPoint.dy;
    _lastFocalPoint = details.focalPoint;

    if (_shouldCommitGestureState()) {
      setState(() {});
      _notifyGestureUpdate();
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    if (!widget.enableGestureControls) return;
    _lastFocalPoint = null;
    _initialViewportScale = null;
    _notifyGestureUpdate();
  }

  double _getShaderTimeSeconds() {
    final elapsedMicros = _shaderTime.elapsedMicroseconds;
    final frameRate = widget.targetFrameRate;
    if (frameRate == null || frameRate <= 0) {
      return elapsedMicros / Duration.microsecondsPerSecond;
    }

    final frameMicros = Duration.microsecondsPerSecond ~/ frameRate;
    if (frameMicros <= 0) {
      return elapsedMicros / Duration.microsecondsPerSecond;
    }

    final snappedMicros = (elapsedMicros ~/ frameMicros) * frameMicros;
    return snappedMicros / Duration.microsecondsPerSecond;
  }

  ShaderUniforms _getFinalUniformValues(
    Size widgetSize, {
    double pointerScale = 1.0,
  }) {
    final currentCustomFloatKeys = widget.uniforms.floats.keys.toSet();
    final removedFloatKeys = _appliedCustomFloatKeys.difference(
      currentCustomFloatKeys,
    );
    for (final key in removedFloatKeys) {
      _uniformsBuilder.removeFloat(key);
    }
    for (final entry in widget.uniforms.floats.entries) {
      _uniformsBuilder.addFloat(entry.key, entry.value);
    }
    _appliedCustomFloatKeys = currentCustomFloatKeys;

    final currentCustomTextureKeys = widget.uniforms.sampler2Ds.keys.toSet();
    final removedTextureKeys = _appliedCustomTextureKeys.difference(
      currentCustomTextureKeys,
    );
    for (final key in removedTextureKeys) {
      _uniformsBuilder.removeTexture(key);
    }
    for (final entry in widget.uniforms.sampler2Ds.entries) {
      _uniformsBuilder.addTexture(entry.key, entry.value);
    }
    _appliedCustomTextureKeys = currentCustomTextureKeys;

    _uniformsBuilder
      ..setTime(_getShaderTimeSeconds())
      ..setResolution(widgetSize.width, widgetSize.height);

    if (widget.enableGestureControls) {
      _uniformsBuilder
        ..setMouse(_mouseX * pointerScale, _mouseY * pointerScale)
        ..setCameraOffset(_cameraOffsetX, _cameraOffsetY)
        ..setViewportScale(_viewportScale);
    } else {
      _uniformsBuilder
        ..setMouse(0, 0)
        ..setCameraOffset(0, 0)
        ..setViewportScale(1);
    }

    return _uniformsBuilder.build();
  }

  bool _shouldCommitGestureState() {
    final throttle = widget.gestureThrottleDuration;
    if (throttle <= Duration.zero) {
      return true;
    }
    if (_gestureThrottle.elapsed >= throttle) {
      _gestureThrottle
        ..reset()
        ..start();
      return true;
    }
    return false;
  }

  Widget _buildShaderPaintLayer(Size outputSize) {
    final baseScale = _normalizedRenderScale;
    final effectiveScale = widget.enableAdaptivePerformance
        ? math.min(baseScale, _adaptiveRenderScale)
        : baseScale;
    final offscreen = effectiveScale < 0.999;
    Size? pixelSize;
    var pointerScale = 1.0;
    if (offscreen) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      pixelSize = Size(
        (outputSize.width * dpr * effectiveScale).roundToDouble().clamp(
          1.0,
          16384.0,
        ),
        (outputSize.height * dpr * effectiveScale).roundToDouble().clamp(
          1.0,
          16384.0,
        ),
      );
      pointerScale = outputSize.width > 0
          ? pixelSize.width / outputSize.width
          : 1.0;
    }

    Widget buildPaint() {
      return CustomPaint(
        size: outputSize,
        painter: RomanticShaderPainter(
          fallbackColor: widget.fallbackColor,
          shader: _fragmentShader!,
          uniformValues: _getFinalUniformValues(
            pixelSize ?? outputSize,
            pointerScale: pointerScale,
          ),
          uniformBindings: widget.uniformBindings,
          offscreenSize: pixelSize,
        ),
      );
    }

    if (widget.animationDuration > Duration.zero) {
      return SizedBox.expand(
        child: AnimatedBuilder(
          animation: _frameGate,
          builder: (context, child) => buildPaint(),
        ),
      );
    }
    return SizedBox.expand(child: buildPaint());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final widgetSize = Size(constraints.maxWidth, constraints.maxHeight);
        // debugPrint('_RomanticShaderWidgetState.build.widgetSize: $widgetSize');
        return Stack(
          fit: StackFit.expand,
          children: [
            // Shader background
            _fragmentShader == null
                ? Container(color: widget.fallbackColor)
                : _buildShaderPaintLayer(widgetSize),

            if (_fragmentShader != null && widget.child != null)
              Positioned.fill(child: widget.child!),

            // Gesture control overlay
            if (widget.enableGestureControls && _fragmentShader != null)
              Listener(
                onPointerSignal: (event) {
                  if (event is PointerScrollEvent) {
                    // Zoom in/out with mouse wheel
                    final zoomDelta = event.scrollDelta.dy > 0 ? 0.9 : 1.1;
                    _viewportScale = (_viewportScale * zoomDelta).clamp(
                      0.1,
                      10.0,
                    );
                    if (_shouldCommitGestureState()) {
                      setState(() {});
                      _notifyGestureUpdate();
                    }
                  }
                },
                child: MouseRegion(
                  onHover: _handlePointerHover,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onScaleStart: _handleScaleStart,
                    onScaleUpdate: _handleScaleUpdate,
                    onScaleEnd: _handleScaleEnd,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _loadShader() async {
    final loadToken = ++_shaderLoadToken;
    try {
      final program = await loadFragmentProgram(widget.shaderAssetPath);
      if (!mounted || loadToken != _shaderLoadToken) {
        return;
      }
      final shader = program.fragmentShader();
      setState(() {
        _fragmentShader?.dispose();
        _fragmentShader = shader;
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'romantic_shader_widget',
          context: ErrorDescription(
            'while loading shader ${widget.shaderAssetPath}',
          ),
        ),
      );

      if (!mounted || loadToken != _shaderLoadToken) {
        return;
      }
      setState(() {
        _fragmentShader?.dispose();
        _fragmentShader = null;
      });
    }
  }
}
