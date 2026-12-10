import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Bridge between a [RomanticShaderController] and the widget it controls.
///
/// Implemented by the widget state. Not meant to be implemented elsewhere.
abstract interface class RomanticShaderControllerDelegate {
  /// Current zoom.
  double get zoom;

  /// Current camera offset.
  Offset get cameraOffset;

  /// Last pointer position in logical pixels.
  Offset get mouse;

  /// Current shader time in seconds.
  double get time;

  /// Restores the initial zoom, offset and rotation.
  void resetCamera();

  /// Sets the shader time back to `initialTime`.
  void resetTime();

  /// Sets the pointer position in logical pixels.
  void setMouse(double x, double y);

  /// Sets zoom and/or camera offset.
  void setCamera({double? zoom, Offset? offset});
}

/// Controls a `RomanticShaderWidget` from code.
///
/// Create it, pass it as `controller`, and call its methods, for example from a
/// button. Dispose it when it is no longer needed.
class RomanticShaderController extends ChangeNotifier {
  RomanticShaderControllerDelegate? _delegate;
  bool _paused = false;

  /// Whether the controller asks the shader to stop advancing time.
  bool get isPaused => _paused;

  /// Whether a widget is currently using this controller.
  bool get isAttached => _delegate != null;

  /// Current zoom, or `1.0` when no widget is attached.
  double get zoom => _delegate?.zoom ?? 1.0;

  /// Current camera offset, or [Offset.zero] when no widget is attached.
  Offset get cameraOffset => _delegate?.cameraOffset ?? Offset.zero;

  /// Last pointer position, or [Offset.zero] when no widget is attached.
  Offset get mouse => _delegate?.mouse ?? Offset.zero;

  /// Current shader time in seconds, or `0.0` when no widget is attached.
  double get time => _delegate?.time ?? 0.0;

  /// Stops shader time. The last frame stays on screen.
  void pause() {
    if (_paused) return;
    _paused = true;
    notifyListeners();
  }

  /// Lets shader time advance again.
  void resume() {
    if (!_paused) return;
    _paused = false;
    notifyListeners();
  }

  /// Restores the initial zoom, offset and rotation.
  void resetCamera() => _delegate?.resetCamera();

  /// Sets the shader time back to the widget's `initialTime`.
  void resetTime() => _delegate?.resetTime();

  /// Sets the pointer position in logical pixels.
  void setMouse(double x, double y) => _delegate?.setMouse(x, y);

  /// Sets zoom and/or camera offset. Zoom is clamped to the widget's limits.
  void setCamera({double? zoom, Offset? offset}) =>
      _delegate?.setCamera(zoom: zoom, offset: offset);

  /// Connects a widget. Called by `RomanticShaderWidget`.
  void attach(RomanticShaderControllerDelegate delegate) {
    _delegate = delegate;
  }

  /// Disconnects [delegate] if it is the current one. Called by the widget.
  void detach(RomanticShaderControllerDelegate delegate) {
    if (identical(_delegate, delegate)) {
      _delegate = null;
    }
  }
}
