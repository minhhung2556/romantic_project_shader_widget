import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/shader_uniforms.dart';

/// Parses all uniform declarations from a GLSL shader source string.
///
/// This parser supports two inputs:
/// - Flutter compiled shader payload metadata (`sksl.uniforms`).
/// - Plain GLSL source text with `uniform` declarations.
///
/// Returns explicit index bindings for float and sampler uniforms.
///
/// Throws [FormatException] if shader source is invalid.
ShaderUniformBindings parseShaderUniforms(
  String shaderSource, {
  Map<String, dynamic>? propertiesJson,
}) {
  if (shaderSource.isEmpty) {
    throw FormatException('Shader source cannot be empty');
  }

  final compiledBindings = _parseCompiledShaderUniforms(shaderSource);
  if (compiledBindings != null) {
    debugPrint(
        'parseShaderUniforms.compiled.bindings: ${compiledBindings.toNamesByType()}');
    return compiledBindings;
  }

  final uniformRegex = RegExp(
    r'uniform\s+(\w+)\s+(\w+)(\s*\[\s*\d*\s*\])?\s*;',
    multiLine: true,
  );

  final matches = uniformRegex.allMatches(shaderSource);
  final floatBindings = <UniformBinding>[];
  final samplerBindings = <UniformBinding>[];

  final propertyIndices = _parsePropertyIndices(propertiesJson);
  var fallbackFloatIndex = 0;
  var fallbackSamplerIndex = 0;

  for (final match in matches) {
    final type = match.group(1)!;
    final name = match.group(2)!;

    if (type == SupportedUniformTypes.float) {
      final index = propertyIndices.floatIndices[name] ?? fallbackFloatIndex;
      floatBindings.add(UniformBinding(name: name, index: index));
      if (!propertyIndices.floatIndices.containsKey(name)) {
        fallbackFloatIndex++;
      }
      continue;
    }

    if (type == SupportedUniformTypes.sampler2D ||
        type == SupportedUniformTypes.flutterSampler2D) {
      final index =
          propertyIndices.samplerIndices[name] ?? fallbackSamplerIndex;
      samplerBindings.add(UniformBinding(name: name, index: index));
      if (!propertyIndices.samplerIndices.containsKey(name)) {
        fallbackSamplerIndex++;
      }
    }
  }

  final bindings = ShaderUniformBindings(
    floatBindings: floatBindings,
    sampler2DBindings: samplerBindings,
  );
  debugPrint('parseShaderUniforms.bindings: ${bindings.toNamesByType()}');
  return bindings;
}

_PropertyUniformIndices _parsePropertyIndices(Map<String, dynamic>? properties) {
  if (properties == null || properties.isEmpty) {
    return const _PropertyUniformIndices();
  }

  final floatIndices = <String, int>{};
  final samplerIndices = <String, int>{};

  var floatIndex = 0;
  var samplerIndex = 0;

  for (final entry in properties.entries) {
    final key = entry.key;
    final value = entry.value;
    if (value is! Map<String, dynamic>) {
      continue;
    }

    final uniformType = value['type'];
    if (uniformType == SupportedUniformTypes.sampler2D ||
        uniformType == SupportedUniformTypes.flutterSampler2D) {
      samplerIndices[key] = samplerIndex;
      samplerIndex++;
      continue;
    }

    final isFloatProperty = value.containsKey('defaultValue') &&
        value.containsKey('min') &&
        value.containsKey('max');
    if (isFloatProperty) {
      floatIndices[key] = floatIndex;
      floatIndex++;
    }
  }

  return _PropertyUniformIndices(
    floatIndices: floatIndices,
    samplerIndices: samplerIndices,
  );
}

class _PropertyUniformIndices {
  final Map<String, int> floatIndices;
  final Map<String, int> samplerIndices;

  const _PropertyUniformIndices({
    this.floatIndices = const {},
    this.samplerIndices = const {},
  });
}

/// Attempts to parse Flutter-compiled shader metadata from [source].
///
/// Returns `null` when [source] is not compiled shader JSON.
ShaderUniformBindings? _parseCompiledShaderUniforms(String source) {
  dynamic decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException {
    return null;
  }

  if (decoded is! Map<String, dynamic>) {
    return null;
  }

  final sksl = decoded['sksl'];
  if (sksl is! Map<String, dynamic>) {
    return null;
  }

  final uniforms = sksl['uniforms'];
  if (uniforms is! List) {
    return null;
  }

  final floatBindings = <UniformBinding>[];
  final samplerBindings = <UniformBinding>[];

  var floatIndex = 0;
  var samplerIndex = 0;

  for (final item in uniforms) {
    if (item is! Map<String, dynamic>) {
      continue;
    }

    final name = item['name'];
    final type = item['type'];
    if (name is! String || type is! int) {
      continue;
    }

    // Flutter-compiled shader metadata: 10=float, 12=sampler2D.
    if (type == 10) {
      floatBindings.add(UniformBinding(name: name, index: floatIndex));
      floatIndex++;
      continue;
    }

    if (type == 12) {
      samplerBindings.add(UniformBinding(name: name, index: samplerIndex));
      samplerIndex++;
    }
  }

  return ShaderUniformBindings(
    floatBindings: floatBindings,
    sampler2DBindings: samplerBindings,
  );
}

/// Reads a shader file and returns all uniform declarations.
Future<ShaderUniformBindings> readShaderUniformsFromFile(
    String filePath) async {
  try {
    final file = File(filePath);
    final shaderSource = await file.readAsString();
    return parseShaderUniforms(shaderSource);
  } on FileSystemException catch (e) {
    debugPrint('readShaderUniformsFromFile.error: $e');
    rethrow;
  } on FormatException {
    rethrow;
  }
}

/// Reads a shader asset and returns all uniform declarations.
///
/// Uses UTF-8 decoding with malformed fallback to handle compiled payloads.
Future<ShaderUniformBindings> readShaderUniformsFromAsset(
    String filePath) async {
  try {
    final byteData = await rootBundle.load(filePath);
    final bytes = byteData.buffer
        .asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);

    String shaderSource;
    try {
      shaderSource = utf8.decode(bytes);
    } on FormatException {
      // Some Android shader assets are not strict UTF-8, but still contain
      // enough text/JSON metadata for uniform extraction.
      shaderSource = const Utf8Decoder(allowMalformed: true).convert(bytes);
    }

    return parseShaderUniforms(shaderSource);
  } on PlatformException catch (e) {
    debugPrint('readShaderUniformsFromAsset.error: $e');
    rethrow;
  } on FormatException {
    rethrow;
  }
}

/// Cache for compiled [ui.FragmentProgram] instances keyed by asset path.
class ShaderProgramCache {
  static final Map<String, ui.FragmentProgram> _cache = {};

  /// Loads and caches a fragment program for [shaderPath].
  static Future<ui.FragmentProgram> load(String shaderPath) async {
    if (_cache.containsKey(shaderPath)) {
      return _cache[shaderPath]!;
    }
    
    try {
      final program = await ui.FragmentProgram.fromAsset(shaderPath);
      _cache[shaderPath] = program;
      return program;
    } on FormatException catch (e) {
      const message = '''Shader format error - this usually means:
1. GLSL syntax is incompatible with Flutter runtime
2. Missing #include <flutter/runtime_effect.glsl>
3. Using unsupported GLSL features
4. Incorrect uniform declarations
5. Invalid precision qualifiers (lowp, mediump, highp)
6. Unsupported texture formats or samplers
7. Missing main() function or incorrect signature
8. Incompatible varying declarations
9. Disallowed built-in variables or functions
10. Version directive mismatch (#version conflicts)''';
      debugPrint('loadFragmentProgram.error: $shaderPath $e');
      throw FormatException('$shaderPath: $message', e.source);
    } on PlatformException catch (e) {
      debugPrint('loadFragmentProgram.error: $shaderPath $e');
      rethrow;
    }
  }

  /// Clears all cached programs.
  static void clear() {
    _cache.clear();
  }
}

/// Loads a fragment program from an asset (cached).
Future<ui.FragmentProgram> loadFragmentProgram(String shaderPath) async {
  return ShaderProgramCache.load(shaderPath);
}
