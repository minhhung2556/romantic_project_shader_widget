import 'package:flutter/foundation.dart';

/// Forwards ticks from a [Listenable] (usually an animation controller),
/// dropping those that arrive sooner than the interval implied by
/// [targetFrameRate].
///
/// This is internal to the package and is not exported.
class FrameGate extends ChangeNotifier {
  /// Creates a gate listening to [source].
  ///
  /// [elapsedMicroseconds] supplies the clock and is mainly useful in tests;
  /// it defaults to a real [Stopwatch].
  FrameGate(this._source, {int Function()? elapsedMicroseconds}) {
    if (elapsedMicroseconds != null) {
      _now = elapsedMicroseconds;
    } else {
      final clock = Stopwatch()..start();
      _now = () => clock.elapsedMicroseconds;
    }
    _lastEmit = _now();
    _source.addListener(_onTick);
  }

  final Listenable _source;
  late final int Function() _now;
  late int _lastEmit;

  /// Maximum notifications per second. `null` or non-positive means no cap.
  int? targetFrameRate;

  void _onTick() {
    final fps = targetFrameRate;
    final now = _now();
    if (fps != null && fps > 0) {
      final interval = Duration.microsecondsPerSecond ~/ fps;
      // Allow a little slack so vsync jitter does not halve the frame rate.
      if (now - _lastEmit < interval * 0.9) {
        return;
      }
    }
    _lastEmit = now;
    notifyListeners();
  }

  @override
  void dispose() {
    _source.removeListener(_onTick);
    super.dispose();
  }
}
