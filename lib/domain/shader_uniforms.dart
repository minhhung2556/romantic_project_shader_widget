import 'dart:ui' as ui;

/// Runtime values passed to a fragment shader for one paint cycle.
///
/// Use [floats] for numeric uniforms and [sampler2Ds] for texture uniforms.
/// [version] is used by painters to detect uniform changes efficiently.
class ShaderUniforms {
  /// Numeric uniform values keyed by uniform name.
  final Map<String, double> floats;

  /// Texture uniforms keyed by uniform name.
  final Map<String, ui.Image> sampler2Ds;

  /// Monotonic change version used by repaint heuristics.
  final int version;

  const ShaderUniforms({
    this.floats = const {},
    this.sampler2Ds = const {},
    this.version = 0,
  });

  /// Returns a copy with selective overrides.
  ShaderUniforms copyWith({
    Map<String, double>? floats,
    Map<String, ui.Image>? sampler2Ds,
    int? version,
  }) {
    return ShaderUniforms(
      floats: floats ?? this.floats,
      sampler2Ds: sampler2Ds ?? this.sampler2Ds,
      version: version ?? this.version,
    );
  }

  /// Disposes all texture images contained in [sampler2Ds].
  ///
  /// Call this only when the images are no longer shared elsewhere.
  void dispose() {
    for (final image in sampler2Ds.values) {
      image.dispose();
    }
  }
}

/// Name-to-index mapping for one shader uniform.
class UniformBinding {
  /// Uniform name declared in shader code.
  final String name;

  /// Binding index used by [ui.FragmentShader.setFloat] or sampler setters.
  final int index;

  const UniformBinding({
    required this.name,
    required this.index,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UniformBinding &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          index == other.index;

  @override
  int get hashCode => name.hashCode ^ index.hashCode;
}

/// Split binding model for float and sampler2D uniforms.
///
/// Instances are commonly produced by [parseShaderUniforms].
class ShaderUniformBindings {
  /// Float uniform bindings.
  final List<UniformBinding> floatBindings;

  /// Sampler2D uniform bindings.
  final List<UniformBinding> sampler2DBindings;

  const ShaderUniformBindings({
    this.floatBindings = const [],
    this.sampler2DBindings = const [],
  });

  /// Builds bindings from legacy grouped names keyed by uniform type.
  ///
  /// Known keys are [SupportedUniformTypes.float],
  /// [SupportedUniformTypes.sampler2D], and
  /// [SupportedUniformTypes.flutterSampler2D].
  factory ShaderUniformBindings.fromNamesByType(
      Map<String, List<String>> namesByType) {
    final floatNames = namesByType[SupportedUniformTypes.float] ?? const [];
    final samplerNames = namesByType[SupportedUniformTypes.sampler2D] ??
        namesByType[SupportedUniformTypes.flutterSampler2D] ??
        const [];

    return ShaderUniformBindings(
      floatBindings: [
        for (var i = 0; i < floatNames.length; i++)
          UniformBinding(name: floatNames[i], index: i),
      ],
      sampler2DBindings: [
        for (var i = 0; i < samplerNames.length; i++)
          UniformBinding(name: samplerNames[i], index: i),
      ],
    );
  }

  /// Converts this binding model to grouped names by uniform type.
  Map<String, List<String>> toNamesByType() {
    return {
      SupportedUniformTypes.float: [for (final b in floatBindings) b.name],
      SupportedUniformTypes.sampler2D: [
        for (final b in sampler2DBindings) b.name
      ],
    };
  }
}

/// Supported uniform type names used by parsing and conversion helpers.
class SupportedUniformTypes {
  /// Single precision numeric uniform.
  static const String float = 'float';

  /// Standard sampler uniform type.
  static const String sampler2D = 'sampler2D';

  /// Flutter runtime metadata may use `shader` for sampler uniforms.
  static const String flutterSampler2D = 'shader';

  /// All known uniform type aliases.
  static const List<String> all = [float, sampler2D, flutterSampler2D];
}

/// Shared built-in uniform names commonly written by [ShaderUniformsBuilder].
class CommonUniformNames {
  /// Elapsed shader time in seconds.
  static const String iTime = 'iTime';

  /// Logical output width in pixels.
  static const String iResolutionX = 'iResolutionX';

  /// Logical output height in pixels.
  static const String iResolutionY = 'iResolutionY';

  /// Pointer X position.
  static const String iMouseX = 'iMouseX';

  /// Pointer Y position.
  static const String iMouseY = 'iMouseY';

  /// Camera zoom scalar for gesture-driven shaders.
  static const String viewportScale = 'viewportScale';

  /// Camera X offset for gesture-driven shaders.
  static const String cameraOffsetX = 'cameraOffsetX';

  /// Camera Y offset for gesture-driven shaders.
  static const String cameraOffsetY = 'cameraOffsetY';

  /// Full set of shared built-in names.
  static const List<String> all = [
    iTime,
    iResolutionX,
    iResolutionY,
    iMouseX,
    iMouseY,
    viewportScale,
    cameraOffsetX,
    cameraOffsetY,
  ];
}
