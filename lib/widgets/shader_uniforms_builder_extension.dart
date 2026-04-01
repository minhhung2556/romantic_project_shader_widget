import '../domain/shader_uniforms.dart';
import '../domain/uniform_value.dart';
import '../utils/image_utils.dart';
import 'shader_uniforms_builder.dart';

/// Convenience texture and bulk merge helpers for [ShaderUniformsBuilder].
extension ShaderUniformsBuilderImageExtension on ShaderUniformsBuilder {
  /// Loads an asset image and binds it to [name] on success.
  ///
  /// Returns `true` when decoding succeeded, otherwise `false`.
  Future<bool> loadTextureAsset(String name, String assetPath) async {
    final result = await loadImageAsset(assetPath);
    if (result.isSuccess) {
      addTexture(name, result.image!);
      return true;
    }
    return false;
  }

  /// Loads a network image and binds it to [name] on success.
  ///
  /// Returns `true` when decoding succeeded, otherwise `false`.
  Future<bool> loadTextureNetwork(String name, String url) async {
    final result = await loadImageNetwork(url);
    if (result.isSuccess) {
      addTexture(name, result.image!);
      return true;
    }
    return false;
  }

  /// Adds each [UniformValue.value] in [properties] as a float uniform.
  ShaderUniformsBuilder addFloats(Map<String, UniformValue> properties) {
    if (properties.isEmpty) return this;

    properties.forEach((key, value) {
      addFloat(key, value.value);
    });

    return this;
  }

  /// Adds all key/value pairs in [properties] as float uniforms.
  ShaderUniformsBuilder addFloatValues(Map<String, double> properties) {
    if (properties.isEmpty) return this;

    properties.forEach((key, value) {
      addFloat(key, value);
    });

    return this;
  }

  /// Merges floats and textures from [uniforms] into this builder.
  ShaderUniformsBuilder mergeFromUniforms(ShaderUniforms uniforms) {
    addFloatValues(uniforms.floats);
    addTextures(uniforms.sampler2Ds);
    return this;
  }

  /// Deprecated alias for [mergeFromUniforms].
  @Deprecated('Use mergeFromUniforms for explicit merge semantics.')
  ShaderUniformsBuilder fromUniforms(ShaderUniforms uniforms) {
    return mergeFromUniforms(uniforms);
  }
}
