/// Tuning values for adaptive render scaling.
///
/// The widget lowers its render scale by [downStep] when the average frame
/// time exceeds `frameBudget * downThreshold`, and raises it by [upStep] when
/// the average falls below `frameBudget * upThreshold`.
class AdaptivePerformanceConfig {
  /// Target frame time.
  final Duration frameBudget;

  /// Lowest render scale adaptive scaling may reach.
  final double minRenderScale;

  /// Minimum interval between two scale adjustments.
  final Duration adjustmentInterval;

  /// Amount subtracted from the scale when frames are too slow.
  final double downStep;

  /// Amount added to the scale when frames are fast enough.
  final double upStep;

  /// Multiplier of [frameBudget] above which the scale is lowered.
  final double downThreshold;

  /// Multiplier of [frameBudget] below which the scale is raised.
  final double upThreshold;

  const AdaptivePerformanceConfig({
    this.frameBudget = const Duration(milliseconds: 16),
    this.minRenderScale = 0.5,
    this.adjustmentInterval = const Duration(milliseconds: 500),
    this.downStep = 0.1,
    this.upStep = 0.05,
    this.downThreshold = 1.1,
    this.upThreshold = 0.75,
  });

  /// Returns a copy with selective overrides.
  AdaptivePerformanceConfig copyWith({
    Duration? frameBudget,
    double? minRenderScale,
    Duration? adjustmentInterval,
    double? downStep,
    double? upStep,
    double? downThreshold,
    double? upThreshold,
  }) {
    return AdaptivePerformanceConfig(
      frameBudget: frameBudget ?? this.frameBudget,
      minRenderScale: minRenderScale ?? this.minRenderScale,
      adjustmentInterval: adjustmentInterval ?? this.adjustmentInterval,
      downStep: downStep ?? this.downStep,
      upStep: upStep ?? this.upStep,
      downThreshold: downThreshold ?? this.downThreshold,
      upThreshold: upThreshold ?? this.upThreshold,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdaptivePerformanceConfig &&
          frameBudget == other.frameBudget &&
          minRenderScale == other.minRenderScale &&
          adjustmentInterval == other.adjustmentInterval &&
          downStep == other.downStep &&
          upStep == other.upStep &&
          downThreshold == other.downThreshold &&
          upThreshold == other.upThreshold;

  @override
  int get hashCode => Object.hash(
    frameBudget,
    minRenderScale,
    adjustmentInterval,
    downStep,
    upStep,
    downThreshold,
    upThreshold,
  );
}
