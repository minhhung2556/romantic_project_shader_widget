/// Flutter package for rendering custom fragment shaders and managing uniforms.
///
/// The package includes three main layers:
/// - Widget rendering with [RomanticShaderWidget].
/// - Uniform modeling/building with [ShaderUniforms] and
///   [ShaderUniformsBuilder].
/// - Shader parsing and conversion helpers such as [parseShaderUniforms] and
///   [ShaderConverter].
///
/// Typical flow:
/// 1. Convert GLSL to Flutter-compatible shader code (optional).
/// 2. Load shader uniform bindings from a compiled shader asset.
/// 3. Build dynamic uniforms and render with [RomanticShaderWidget].
///
/// ```dart
/// final bindings = await readShaderUniformsFromAsset(
///   'assets/generated_shaders/nebula.frag',
/// );
///
/// final uniforms = ShaderUniformsBuilder()
///   ..setTime(1.2)
///   ..setResolution(1080, 1920);
///
/// RomanticShaderWidget(
///   shaderAssetPath: 'assets/generated_shaders/nebula.frag',
///   uniformBindings: bindings,
///   uniforms: uniforms.build(),
/// );
/// ```
library;

export './domain/index.dart';
export './utils/index.dart';
export './widgets/index.dart';
