/// Accumulates shader time with support for pausing, scaling and resetting.
///
/// Time only advances while [paused] is `false`, so pausing and resuming never
/// makes `iTime` jump. Not exported; used by `RomanticShaderWidget`.
class ShaderClock {
  ShaderClock({double initialTime = 0.0, int Function()? elapsedMicroseconds})
    : _initialTime = initialTime,
      _time = initialTime {
    if (elapsedMicroseconds != null) {
      _elapsedMicroseconds = elapsedMicroseconds;
    } else {
      final stopwatch = Stopwatch()..start();
      _elapsedMicroseconds = () => stopwatch.elapsedMicroseconds;
    }
    _last = _elapsedMicroseconds();
  }

  late final int Function() _elapsedMicroseconds;
  late int _last;
  double _initialTime;
  double _time;
  double _timeScale = 1.0;
  bool _paused = false;

  /// Value `reset` returns to.
  set initialTime(double value) => _initialTime = value;

  /// Speed multiplier of the clock.
  double get timeScale => _timeScale;
  set timeScale(double value) {
    advance();
    _timeScale = value;
  }

  /// Whether the clock is stopped.
  bool get paused => _paused;
  set paused(bool value) {
    advance();
    _paused = value;
  }

  /// Moves the clock forward by the real time elapsed since the last call.
  void advance() {
    final now = _elapsedMicroseconds();
    final delta = now - _last;
    _last = now;
    if (!_paused && delta > 0) {
      _time += delta / Duration.microsecondsPerSecond * _timeScale;
    }
  }

  /// Sets the time back to the initial time.
  void reset() {
    advance();
    _time = _initialTime;
  }

  /// Current time in seconds.
  ///
  /// When [frameRate] is positive the value is snapped down to a multiple of
  /// one frame interval.
  double seconds({int? frameRate}) {
    advance();
    if (frameRate == null || frameRate <= 0) return _time;
    final frameMicros = Duration.microsecondsPerSecond ~/ frameRate;
    if (frameMicros <= 0) return _time;
    final micros = (_time * Duration.microsecondsPerSecond).floor();
    final snapped = (micros ~/ frameMicros) * frameMicros;
    return snapped / Duration.microsecondsPerSecond;
  }
}
