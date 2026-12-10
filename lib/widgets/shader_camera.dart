import 'dart:ui';

/// Pan, zoom and rotation state driven by gestures.
///
/// Not exported; used by `RomanticShaderWidget`. The public fields are the
/// configuration, which the widget refreshes on every update.
class ShaderCamera {
  double minZoom = 0.1;
  double maxZoom = 10.0;
  double initialZoom = 1.0;
  Offset initialOffset = Offset.zero;
  double panSensitivity = 0.02;
  bool invertPan = false;
  double scrollZoomStep = 0.1;
  bool enablePan = true;
  bool enableZoom = true;

  double zoom = 1.0;
  double offsetX = 0.0;
  double offsetY = 0.0;
  double rotation = 0.0;

  double _startZoom = 1.0;
  double _startRotation = 0.0;

  double _clampZoom(double value) {
    final low = minZoom < maxZoom ? minZoom : maxZoom;
    final high = minZoom < maxZoom ? maxZoom : minZoom;
    return value.clamp(low, high).toDouble();
  }

  /// Applies the initial zoom, offset and rotation.
  void reset() {
    zoom = _clampZoom(initialZoom);
    offsetX = initialOffset.dx;
    offsetY = initialOffset.dy;
    rotation = 0.0;
  }

  /// Keeps the current zoom inside the configured limits.
  void clampToLimits() {
    zoom = _clampZoom(zoom);
  }

  /// Sets zoom and/or offset directly. Zoom is clamped to the limits.
  void set({double? newZoom, Offset? newOffset}) {
    if (newZoom != null) zoom = _clampZoom(newZoom);
    if (newOffset != null) {
      offsetX = newOffset.dx;
      offsetY = newOffset.dy;
    }
  }

  /// Remembers the state at the start of a pinch or drag.
  void beginGesture() {
    _startZoom = zoom;
    _startRotation = rotation;
  }

  /// Applies one scale update. Returns `true` when anything changed.
  bool updateGesture({
    required double scale,
    required Offset focalDelta,
    required double rotationDelta,
  }) {
    var changed = false;
    if (enableZoom && (scale - 1.0).abs() > 0.01) {
      final next = _clampZoom(_startZoom * scale);
      if (next != zoom) changed = true;
      zoom = next;
    }
    if (enablePan && focalDelta != Offset.zero) {
      final sensitivity = panSensitivity.clamp(0.0001, 1.0).toDouble();
      final sign = invertPan ? 1.0 : -1.0;
      offsetX += sign * focalDelta.dx * sensitivity;
      offsetY += sign * focalDelta.dy * sensitivity;
      changed = true;
    }
    if (rotationDelta != 0.0) {
      rotation = _startRotation + rotationDelta;
      changed = true;
    }
    return changed;
  }

  /// Applies one mouse wheel step. Returns `true` when the zoom changed.
  bool scrollZoom(double scrollDeltaY) {
    if (!enableZoom || scrollDeltaY == 0) return false;
    final step = scrollZoomStep.clamp(0.0, 0.9).toDouble();
    final factor = scrollDeltaY > 0 ? 1.0 - step : 1.0 + step;
    final next = _clampZoom(zoom * factor);
    final changed = next != zoom;
    zoom = next;
    return changed;
  }
}
