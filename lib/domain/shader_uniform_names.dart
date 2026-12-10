import 'shader_uniforms.dart';

/// Names of the built-in uniforms written by the widget.
///
/// Defaults match [CommonUniformNames]. Override only the names your shader
/// declares differently, for example `ShaderUniformNames(time: 'uTime')`.
class ShaderUniformNames {
  /// Elapsed time in seconds.
  final String time;

  /// Output width in pixels.
  final String resolutionX;

  /// Output height in pixels.
  final String resolutionY;

  /// Pointer X position.
  final String mouseX;

  /// Pointer Y position. The widget flips this value against [resolutionY].
  final String mouseY;

  /// Camera zoom scalar.
  final String viewportScale;

  /// Camera X offset.
  final String cameraOffsetX;

  /// Camera Y offset.
  final String cameraOffsetY;

  const ShaderUniformNames({
    this.time = CommonUniformNames.iTime,
    this.resolutionX = CommonUniformNames.iResolutionX,
    this.resolutionY = CommonUniformNames.iResolutionY,
    this.mouseX = CommonUniformNames.iMouseX,
    this.mouseY = CommonUniformNames.iMouseY,
    this.viewportScale = CommonUniformNames.viewportScale,
    this.cameraOffsetX = CommonUniformNames.cameraOffsetX,
    this.cameraOffsetY = CommonUniformNames.cameraOffsetY,
  });

  /// `true` when every name equals its [CommonUniformNames] default.
  bool get isDefault => this == const ShaderUniformNames();

  /// Returns a copy with selective overrides.
  ShaderUniformNames copyWith({
    String? time,
    String? resolutionX,
    String? resolutionY,
    String? mouseX,
    String? mouseY,
    String? viewportScale,
    String? cameraOffsetX,
    String? cameraOffsetY,
  }) {
    return ShaderUniformNames(
      time: time ?? this.time,
      resolutionX: resolutionX ?? this.resolutionX,
      resolutionY: resolutionY ?? this.resolutionY,
      mouseX: mouseX ?? this.mouseX,
      mouseY: mouseY ?? this.mouseY,
      viewportScale: viewportScale ?? this.viewportScale,
      cameraOffsetX: cameraOffsetX ?? this.cameraOffsetX,
      cameraOffsetY: cameraOffsetY ?? this.cameraOffsetY,
    );
  }

  /// Returns a copy of [floats] with the default built-in names replaced by
  /// the names of this instance. Other keys are kept as they are.
  Map<String, double> rename(Map<String, double> floats) {
    if (isDefault) return floats;
    final mapping = <String, String>{
      CommonUniformNames.iTime: time,
      CommonUniformNames.iResolutionX: resolutionX,
      CommonUniformNames.iResolutionY: resolutionY,
      CommonUniformNames.iMouseX: mouseX,
      CommonUniformNames.iMouseY: mouseY,
      CommonUniformNames.viewportScale: viewportScale,
      CommonUniformNames.cameraOffsetX: cameraOffsetX,
      CommonUniformNames.cameraOffsetY: cameraOffsetY,
    };
    return {
      for (final entry in floats.entries)
        mapping[entry.key] ?? entry.key: entry.value,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShaderUniformNames &&
          time == other.time &&
          resolutionX == other.resolutionX &&
          resolutionY == other.resolutionY &&
          mouseX == other.mouseX &&
          mouseY == other.mouseY &&
          viewportScale == other.viewportScale &&
          cameraOffsetX == other.cameraOffsetX &&
          cameraOffsetY == other.cameraOffsetY;

  @override
  int get hashCode => Object.hash(
    time,
    resolutionX,
    resolutionY,
    mouseX,
    mouseY,
    viewportScale,
    cameraOffsetX,
    cameraOffsetY,
  );
}
