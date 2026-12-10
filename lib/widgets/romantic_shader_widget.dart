import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/index.dart';
import '../utils/shader_utils.dart';
import 'frame_gate.dart';
import 'romantic_shader_controller.dart';
import 'romantic_shader_painter.dart';
import 'shader_camera.dart';
import 'shader_clock.dart';
import 'shader_uniforms_builder.dart';

/// Builds the widget shown while the shader is loading.
typedef RomanticShaderLoadingBuilder = Widget Function(BuildContext context);

/// Builds the widget shown when the shader failed to load.
typedef RomanticShaderErrorBuilder = Widget Function(
  BuildContext context,
  Object error,
  StackTrace stackTrace,
);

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

  /// Background color shown while the shader loads or when it fails to load,
  /// unless [loadingBuilder] or [errorBuilder] provide something else.
  final Color fallbackColor;

  /// Builds the content shown while the shader is loading.
  /// Defaults to a box filled with [fallbackColor].
  final RomanticShaderLoadingBuilder? loadingBuilder;

  /// Builds the content shown when the shader failed to load.
  /// Defaults to a box filled with [fallbackColor].
  final RomanticShaderErrorBuilder? errorBuilder;

  /// Called once the shader has been loaded and is ready to paint.
  final VoidCallback? onLoaded;

  /// Called when the shader fails to load.
  final void Function(Object error, StackTrace stackTrace)? onError;

  /// Controls this widget from code (reset, pause, set camera or pointer).
  final RomanticShaderController? controller;

  /// Master switch for gesture input. When `false`, every gesture option
  /// below is ignored and the shader receives zero pointer and camera values.
  final bool enableGestureControls;

  /// Enables dragging to move the camera offset.
  final bool enablePan;

  /// Enables pinch and mouse wheel zoom.
  final bool enableZoom;

  /// Enables tracking of the hovering mouse pointer.
  final bool enableHover;

  /// Enables mouse wheel zoom. Requires [enableZoom] as well.
  final bool enableScrollZoom;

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

  /// Called with the accumulated two-finger rotation, in radians, while the
  /// user rotates. The value is not sent to the shader.
  final ValueChanged<double>? onRotationUpdate;

  /// Called when the widget is tapped (gestures must be enabled).
  final VoidCallback? onTap;

  /// Called when the widget is double tapped (gestures must be enabled).
  final VoidCallback? onDoubleTap;

  /// Resets zoom, camera offset and rotation to their initial values on
  /// double tap.
  final bool resetOnDoubleTap;

  /// Pan speed when [panSensitivity] is `null`; also kept for compatibility.
  final double mouseSensitivity;

  /// Pan speed. Higher is faster. Falls back to [mouseSensitivity].
  final double? panSensitivity;

  /// Reverses the direction of the camera offset while dragging.
  final bool invertPan;

  /// Lowest allowed zoom.
  final double minZoom;

  /// Highest allowed zoom.
  final double maxZoom;

  /// Zoom applied at start and after a reset.
  final double initialZoom;

  /// Camera offset applied at start and after a reset.
  final Offset initialCameraOffset;

  /// Fraction added or removed from the zoom per mouse wheel step
  /// (`0.1` zooms by 10 %).
  final double scrollZoomStep;

  /// Shader uniforms that is defined in the shader file.
  /// Indexing is explicit and based on shader binding order.
  final ShaderUniformBindings uniformBindings;

  /// Names of the built-in uniforms. Override when the shader declares them
  /// differently from the defaults (`iTime`, `iResolutionX`, ...).
  final ShaderUniformNames uniformNames;

  /// When `true`, a binding without a value is reported as an error and
  /// [fallbackColor] is painted. When `false`, it is logged once in debug mode.
  final bool strictUniforms;

  /// Repeating animation duration. A value above zero turns animation on and
  /// repaints the shader on every frame; zero keeps it static until a gesture
  /// or rebuild. The duration itself does not affect `iTime`.
  final Duration animationDuration;

  /// Speed of `iTime`: `1.0` is real time, `0.5` is half speed.
  final double timeScale;

  /// Value of `iTime` at start and after `resetTime`.
  final double initialTime;

  /// Stops `iTime` and animation while `true`. The last frame stays visible.
  final bool paused;

  /// Stops `iTime` and animation while the app is not in the foreground.
  final bool pauseWhenInactive;

  /// Throttles gesture-driven state commits to reduce repaint pressure.
  final Duration gestureThrottleDuration;

  /// Shader render scale relative to the device's physical pixels.
  ///
  /// Values < 1.0 render the shader into a smaller offscreen image that is
  /// scaled up to fill the widget. The GPU shades fewer pixels, so heavy
  /// shaders run faster at the cost of detail. Values > 1.0 (up to
  /// [maxRenderScale]) supersample for a sharper result. `iResolution` is the
  /// offscreen size.
  final double renderScale;

  /// Upper limit of [renderScale]. Raise it (up to 4.0) to allow
  /// supersampling.
  final double maxRenderScale;

  /// Upper limit of the offscreen image size, in pixels (width times height).
  /// When the scaled size is larger, it is reduced to fit. `null` means no
  /// limit.
  final int? maxRenderPixels;

  /// Sampling quality used to scale the offscreen image up or down.
  final FilterQuality filterQuality;

  /// Optional frame rate cap for animated shaders.
  ///
  /// When set (for example, 30), the shader repaints at most that many times
  /// per second and iTime advances in discrete frame steps. This reduces GPU
  /// load on high-refresh displays.
  final int? targetFrameRate;

  /// Dynamically adjusts internal render scale based on frame timings.
  final bool enableAdaptivePerformance;

  /// Frame budget used by adaptive performance logic.
  /// Ignored when [adaptiveConfig] is set.
  final Duration adaptiveFrameBudget;

  /// Lower bound used by adaptive performance scaling.
  /// Ignored when [adaptiveConfig] is set.
  final double adaptiveMinRenderScale;

  /// Minimum interval between adaptive scale adjustments.
  /// Ignored when [adaptiveConfig] is set.
  final Duration adaptiveAdjustmentInterval;

  /// Full tuning of adaptive scaling. When set, it replaces
  /// [adaptiveFrameBudget], [adaptiveMinRenderScale] and
  /// [adaptiveAdjustmentInterval].
  final AdaptivePerformanceConfig? adaptiveConfig;

  const RomanticShaderWidget({
    super.key,
    required this.shaderAssetPath,
    this.child,
    this.fallbackColor = Colors.transparent,
    this.loadingBuilder,
    this.errorBuilder,
    this.onLoaded,
    this.onError,
    this.controller,
    this.enableGestureControls = true,
    this.enablePan = true,
    this.enableZoom = true,
    this.enableHover = true,
    this.enableScrollZoom = true,
    this.onGestureUpdate,
    this.onRotationUpdate,
    this.onTap,
    this.onDoubleTap,
    this.resetOnDoubleTap = false,
    this.mouseSensitivity = 0.02, // more sensitive = faster.
    this.panSensitivity,
    this.invertPan = false,
    this.minZoom = 0.1,
    this.maxZoom = 10.0,
    this.initialZoom = 1.0,
    this.initialCameraOffset = Offset.zero,
    this.scrollZoomStep = 0.1,
    this.uniforms = const ShaderUniforms(),
    required this.uniformBindings,
    this.uniformNames = const ShaderUniformNames(),
    this.strictUniforms = false,
    this.animationDuration = Duration.zero,
    this.timeScale = 1.0,
    this.initialTime = 0.0,
    this.paused = false,
    this.pauseWhenInactive = false,
    this.gestureThrottleDuration = const Duration(milliseconds: 16),
    this.renderScale = 1.0,
    this.maxRenderScale = 1.0,
    this.maxRenderPixels,
    this.filterQuality = FilterQuality.low,
    this.targetFrameRate,
    this.enableAdaptivePerformance = false,
    this.adaptiveFrameBudget = const Duration(milliseconds: 16),
    this.adaptiveMinRenderScale = 0.5,
    this.adaptiveAdjustmentInterval = const Duration(milliseconds: 500),
    this.adaptiveConfig,
  });

  @override
  State<RomanticShaderWidget> createState() => _RomanticShaderWidgetState();
}

class _RomanticShaderWidgetState extends State<RomanticShaderWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver
    implements RomanticShaderControllerDelegate {
  late AnimationController _animationController;
  late final ShaderUniformsBuilder _uniformsBuilder;
  late final FrameGate _frameGate;
  late final ShaderClock _clock;
  final ShaderCamera _camera = ShaderCamera();
  double _mouseX = 0.0;
  double _mouseY = 0.0;
  Offset? _lastFocalPoint;
  ui.FragmentShader? _fragmentShader;
  Object? _loadError;
  StackTrace? _loadStackTrace;
  final Stopwatch _gestureThrottle = Stopwatch();
  final Stopwatch _adaptiveAdjustmentThrottle = Stopwatch();
  Set<String> _appliedCustomFloatKeys = <String>{};
  Set<String> _appliedCustomTextureKeys = <String>{};
  double _adaptiveRenderScale = 1.0;
  bool _isTimingsCallbackRegistered = false;
  int _shaderLoadToken = 0;
  bool _tickerEnabled = true;
  AppLifecycleState _lifecycleState = AppLifecycleState.resumed;

  AdaptivePerformanceConfig get _adaptive =>
      widget.adaptiveConfig ??
      AdaptivePerformanceConfig(
        frameBudget: widget.adaptiveFrameBudget,
        minRenderScale: widget.adaptiveMinRenderScale,
        adjustmentInterval: widget.adaptiveAdjustmentInterval,
      );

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
    _clock = ShaderClock(initialTime: widget.initialTime)
      ..timeScale = widget.timeScale;
    _applyCameraConfig();
    _camera.reset();
    _adaptiveRenderScale = _normalizedRenderScale;
    _gestureThrottle.start();
    _adaptiveAdjustmentThrottle.start();
    _lifecycleState =
        WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    widget.controller?.attach(this);
    widget.controller?.addListener(_syncPause);
    _updateAdaptivePerformanceSubscription();
    _loadShader();
    _syncPause();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled != _tickerEnabled) {
      _tickerEnabled = enabled;
      _syncPause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycleState = state;
    if (widget.pauseWhenInactive) {
      _syncPause();
    }
  }

  void _applyCameraConfig() {
    _camera
      ..minZoom = widget.minZoom
      ..maxZoom = widget.maxZoom
      ..initialZoom = widget.initialZoom
      ..initialOffset = widget.initialCameraOffset
      ..panSensitivity = widget.panSensitivity ?? widget.mouseSensitivity
      ..invertPan = widget.invertPan
      ..scrollZoomStep = widget.scrollZoomStep
      ..enablePan = widget.enablePan
      ..enableZoom = widget.enableZoom;
  }

  bool get _effectivePaused =>
      widget.paused ||
      (widget.controller?.isPaused ?? false) ||
      !_tickerEnabled ||
      (widget.pauseWhenInactive &&
          _lifecycleState != AppLifecycleState.resumed);

  void _syncPause() {
    if (!mounted) return;
    _clock.paused = _effectivePaused;
    _checkForAnimation();
  }

  void _checkForAnimation() {
    if (_effectivePaused) {
      _animationController.stop();
      return;
    }
    if (widget.animationDuration > Duration.zero) {
      if (!_animationController.isAnimating) {
        _animationController.repeat();
      }
    } else {
      _animationController.stop();
      _animationController.value = 0.0;
    }
  }

  @override
  void didUpdateWidget(RomanticShaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_syncPause);
      oldWidget.controller?.detach(this);
      widget.controller?.attach(this);
      widget.controller?.addListener(_syncPause);
    }

    if (oldWidget.shaderAssetPath != widget.shaderAssetPath ||
        (_fragmentShader == null && _loadError == null)) {
      _loadShader();
    }
    _frameGate.targetFrameRate = widget.targetFrameRate;
    if (oldWidget.animationDuration != widget.animationDuration) {
      _animationController.stop();
      _animationController.duration = widget.animationDuration;
    }

    _clock
      ..initialTime = widget.initialTime
      ..timeScale = widget.timeScale;
    _applyCameraConfig();
    _camera.clampToLimits();

    final adaptiveConfigChanged =
        oldWidget.enableAdaptivePerformance !=
            widget.enableAdaptivePerformance ||
        oldWidget.adaptiveFrameBudget != widget.adaptiveFrameBudget ||
        oldWidget.adaptiveAdjustmentInterval !=
            widget.adaptiveAdjustmentInterval ||
        oldWidget.adaptiveConfig != widget.adaptiveConfig;
    if (adaptiveConfigChanged) {
      _updateAdaptivePerformanceSubscription();
    }

    final scaleConfigChanged =
        oldWidget.renderScale != widget.renderScale ||
        oldWidget.maxRenderScale != widget.maxRenderScale ||
        oldWidget.adaptiveMinRenderScale != widget.adaptiveMinRenderScale ||
        oldWidget.adaptiveConfig != widget.adaptiveConfig;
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

    _syncPause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller?.removeListener(_syncPause);
    widget.controller?.detach(this);
    _shaderLoadToken++;
    _fragmentShader?.dispose();
    _fragmentShader = null;
    _removeAdaptiveTimingsCallbackIfRegistered();
    _frameGate.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // --- RomanticShaderControllerDelegate -------------------------------------

  @override
  double get zoom => _camera.zoom;

  @override
  Offset get cameraOffset => Offset(_camera.offsetX, _camera.offsetY);

  @override
  Offset get mouse => Offset(_mouseX, _mouseY);

  @override
  double get time => _clock.seconds(frameRate: widget.targetFrameRate);

  @override
  void resetCamera() {
    _camera.reset();
    _commitNow();
    widget.onRotationUpdate?.call(_camera.rotation);
  }

  @override
  void resetTime() {
    _clock.reset();
    _commitNow(notify: false);
  }

  @override
  void setMouse(double x, double y) {
    _mouseX = x;
    _mouseY = y;
    _commitNow();
  }

  @override
  void setCamera({double? zoom, Offset? offset}) {
    _camera.set(newZoom: zoom, newOffset: offset);
    _commitNow();
  }

  void _commitNow({bool notify = true}) {
    if (!mounted) return;
    setState(() {});
    if (notify) _notifyGestureUpdate();
  }

  // --------------------------------------------------------------------------

  double get _normalizedMaxRenderScale =>
      widget.maxRenderScale.clamp(0.1, 4.0).toDouble();

  double get _normalizedRenderScale =>
      widget.renderScale.clamp(0.1, _normalizedMaxRenderScale).toDouble();

  double get _normalizedAdaptiveMinRenderScale =>
      _adaptive.minRenderScale.clamp(0.1, _normalizedRenderScale).toDouble();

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

    final config = _adaptive;
    final adjustmentInterval = config.adjustmentInterval;
    if (adjustmentInterval > Duration.zero &&
        _adaptiveAdjustmentThrottle.elapsed < adjustmentInterval) {
      return;
    }
    _adaptiveAdjustmentThrottle
      ..reset()
      ..start();

    final budgetMicros = config.frameBudget.inMicroseconds;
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

    if (avgMicros > budgetMicros * config.downThreshold) {
      nextScale = (nextScale - config.downStep).clamp(minScale, maxScale);
    } else if (avgMicros < budgetMicros * config.upThreshold) {
      nextScale = (nextScale + config.upStep).clamp(minScale, maxScale);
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
      _camera.offsetX,
      _camera.offsetY,
      _camera.zoom,
    );
  }

  void _handlePointerHover(PointerHoverEvent event) {
    if (!widget.enableGestureControls || !widget.enableHover) return;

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
    _camera.beginGesture();
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    if (!widget.enableGestureControls) return;

    final focalDelta = _lastFocalPoint == null
        ? Offset.zero
        : details.focalPoint - _lastFocalPoint!;
    final rotationBefore = _camera.rotation;
    _camera.updateGesture(
      scale: details.scale,
      focalDelta: focalDelta,
      rotationDelta: details.rotation,
    );

    _mouseX = details.localFocalPoint.dx;
    _mouseY = details.localFocalPoint.dy;
    _lastFocalPoint = details.focalPoint;

    if (_camera.rotation != rotationBefore) {
      widget.onRotationUpdate?.call(_camera.rotation);
    }

    if (_shouldCommitGestureState()) {
      setState(() {});
      _notifyGestureUpdate();
    }
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    if (!widget.enableGestureControls) return;
    _lastFocalPoint = null;
    _notifyGestureUpdate();
  }

  void _handleDoubleTap() {
    if (widget.resetOnDoubleTap) {
      resetCamera();
    }
    widget.onDoubleTap?.call();
  }

  void _handleScroll(PointerSignalEvent event) {
    if (!widget.enableGestureControls || !widget.enableScrollZoom) return;
    if (event is! PointerScrollEvent) return;
    if (_camera.scrollZoom(event.scrollDelta.dy) &&
        _shouldCommitGestureState()) {
      setState(() {});
      _notifyGestureUpdate();
    }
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
      ..setTime(_clock.seconds(frameRate: widget.targetFrameRate))
      ..setResolution(widgetSize.width, widgetSize.height);

    if (widget.enableGestureControls) {
      _uniformsBuilder
        ..setMouse(_mouseX * pointerScale, _mouseY * pointerScale)
        ..setCameraOffset(_camera.offsetX, _camera.offsetY)
        ..setViewportScale(_camera.zoom);
    } else {
      _uniformsBuilder
        ..setMouse(0, 0)
        ..setCameraOffset(0, 0)
        ..setViewportScale(1);
    }

    final built = _uniformsBuilder.build();
    if (widget.uniformNames.isDefault) {
      return built;
    }
    return built.copyWith(floats: widget.uniformNames.rename(built.floats));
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

    final dpr = MediaQuery.devicePixelRatioOf(context);
    var pixelWidth = outputSize.width * dpr * effectiveScale;
    var pixelHeight = outputSize.height * dpr * effectiveScale;
    var capped = false;
    final maxPixels = widget.maxRenderPixels;
    final pixelCount = pixelWidth * pixelHeight;
    if (maxPixels != null && maxPixels > 0 && pixelCount > maxPixels) {
      final factor = math.sqrt(maxPixels / pixelCount);
      pixelWidth *= factor;
      pixelHeight *= factor;
      capped = true;
    }

    final offscreen = capped || (effectiveScale - 1.0).abs() >= 0.001;
    Size? pixelSize;
    var pointerScale = 1.0;
    if (offscreen) {
      pixelSize = Size(
        pixelWidth.roundToDouble().clamp(1.0, 16384.0),
        pixelHeight.roundToDouble().clamp(1.0, 16384.0),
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
          filterQuality: widget.filterQuality,
          uniformNames: widget.uniformNames,
          strictUniforms: widget.strictUniforms,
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

  Widget _buildPlaceholder(BuildContext context) {
    final error = _loadError;
    if (error != null) {
      final builder = widget.errorBuilder;
      if (builder != null) {
        return builder(context, error, _loadStackTrace ?? StackTrace.empty);
      }
    } else {
      final builder = widget.loadingBuilder;
      if (builder != null) {
        return builder(context);
      }
    }
    return Container(color: widget.fallbackColor);
  }

  Widget _buildGestureOverlay() {
    final handlesDoubleTap =
        widget.resetOnDoubleTap || widget.onDoubleTap != null;
    return Listener(
      onPointerSignal: _handleScroll,
      child: MouseRegion(
        onHover: _handlePointerHover,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onScaleStart: _handleScaleStart,
          onScaleUpdate: _handleScaleUpdate,
          onScaleEnd: _handleScaleEnd,
          onTap: widget.onTap,
          onDoubleTap: handlesDoubleTap ? _handleDoubleTap : null,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final widgetSize = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          fit: StackFit.expand,
          children: [
            // Shader background
            _fragmentShader == null
                ? _buildPlaceholder(context)
                : _buildShaderPaintLayer(widgetSize),

            if (_fragmentShader != null && widget.child != null)
              Positioned.fill(child: widget.child!),

            // Gesture control overlay
            if (widget.enableGestureControls && _fragmentShader != null)
              _buildGestureOverlay(),
          ],
        );
      },
    );
  }

  Future<void> _loadShader() async {
    final loadToken = ++_shaderLoadToken;
    _loadError = null;
    _loadStackTrace = null;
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
      widget.onLoaded?.call();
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
        _loadError = error;
        _loadStackTrace = stackTrace;
      });
      widget.onError?.call(error, stackTrace);
    }
  }
}
