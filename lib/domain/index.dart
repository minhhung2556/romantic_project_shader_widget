/// Domain models for shader uniforms, bindings, and editable values.
///
/// Exports:
/// - [ShaderUniforms]: runtime float and sampler values.
/// - [ShaderUniformBindings]: explicit binding indices read from shader metadata.
/// - [ShaderUniformNames]: names of the built-in uniforms.
/// - [AdaptivePerformanceConfig]: tuning values for adaptive render scaling.
/// - [UniformValue]: ranged float value model for control surfaces.
library;

export 'adaptive_performance_config.dart';
export 'shader_uniform_names.dart';
export 'shader_uniforms.dart';
export 'uniform_value.dart';
