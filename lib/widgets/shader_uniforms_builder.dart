import 'dart:ui' as ui;

import '../domain/shader_uniforms.dart';

/// Fluent builder for assembling [ShaderUniforms].
///
/// The builder tracks an internal version and increments it only when values
/// actually change.
class ShaderUniformsBuilder {
  final Map<String, double> _floats = {};
  final Map<String, ui.Image> _textures = {};
  int _version = 0;

  ShaderUniformsBuilder();

  /// Merges all texture uniforms and updates version for changed entries.
  ShaderUniformsBuilder addTextures(Map<String, ui.Image> textures) {
    for (final entry in textures.entries) {
      if (_textures[entry.key] != entry.value) {
        _textures[entry.key] = entry.value;
        _version++;
      }
    }
    return this;
  }

  /// Sets one float uniform value.
  ShaderUniformsBuilder addFloat(String name, double value) {
    if (_floats[name] != value) {
      _floats[name] = value;
      _version++;
    }
    return this;
  }

  /// Sets one sampler2D uniform image.
  ShaderUniformsBuilder addTexture(String name, ui.Image texture) {
    if (_textures[name] != texture) {
      _textures[name] = texture;
      _version++;
    }
    return this;
  }

  /// Sets [CommonUniformNames.iTime]. Null maps to `0.0`.
  ShaderUniformsBuilder setTime(double? value) {
    final v = value ?? 0.0;
    if (_floats[CommonUniformNames.iTime] != v) {
      _floats[CommonUniformNames.iTime] = v;
      _version++;
    }
    return this;
  }

  /// Sets [CommonUniformNames.iResolutionX] and [CommonUniformNames.iResolutionY].
  ShaderUniformsBuilder setResolution(double w, double h) {
    if (_floats[CommonUniformNames.iResolutionX] != w ||
        _floats[CommonUniformNames.iResolutionY] != h) {
      _floats[CommonUniformNames.iResolutionX] = w;
      _floats[CommonUniformNames.iResolutionY] = h;
      _version++;
    }
    return this;
  }

  /// Sets [CommonUniformNames.iMouseX] and [CommonUniformNames.iMouseY].
  ShaderUniformsBuilder setMouse(double x, double y) {
    if (_floats[CommonUniformNames.iMouseX] != x ||
        _floats[CommonUniformNames.iMouseY] != y) {
      _floats[CommonUniformNames.iMouseX] = x;
      _floats[CommonUniformNames.iMouseY] = y;
      _version++;
    }
    return this;
  }

  /// Sets [CommonUniformNames.viewportScale].
  ShaderUniformsBuilder setViewportScale(double scale) {
    if (_floats[CommonUniformNames.viewportScale] != scale) {
      _floats[CommonUniformNames.viewportScale] = scale;
      _version++;
    }
    return this;
  }

  /// Sets [CommonUniformNames.cameraOffsetX] and [CommonUniformNames.cameraOffsetY].
  ShaderUniformsBuilder setCameraOffset(double x, double y) {
    if (_floats[CommonUniformNames.cameraOffsetX] != x ||
        _floats[CommonUniformNames.cameraOffsetY] != y) {
      _floats[CommonUniformNames.cameraOffsetX] = x;
      _floats[CommonUniformNames.cameraOffsetY] = y;
      _version++;
    }
    return this;
  }

  /// Removes one float uniform value.
  ShaderUniformsBuilder removeFloat(String name) {
    if (_floats.remove(name) != null) {
      _version++;
    }
    return this;
  }

  /// Removes one sampler2D uniform value.
  ShaderUniformsBuilder removeTexture(String name) {
    if (_textures.remove(name) != null) {
      _version++;
    }
    return this;
  }

  /// Builds an immutable snapshot of current uniform values.
  ShaderUniforms build() => ShaderUniforms(
        floats: _floats,
        sampler2Ds: _textures,
        version: _version,
      );
}
