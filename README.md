# Romantic Project - Shader Widget

Render GLSL fragment shaders in Flutter with `RomanticShaderWidget`, and convert Shadertoy-style GLSL into Flutter-compatible fragment shaders with the built-in `shader_converter` CLI.

## Demo

![Demo](demo.gif)

## Features

- Render runtime fragment shaders with `RomanticShaderWidget` and `RomanticShaderPainter`.
- Gesture controls (pan, zoom, mouse tracking) and an optional child widget drawn over the shader.
- Performance controls: render scale, target frame rate and adaptive render scale.
- Read uniform metadata from compiled shaders or GLSL source into `ShaderUniformBindings`.
- Build and update `float` and `sampler2D` uniforms with `ShaderUniformsBuilder`, including image loading from assets and the network.
- Convert Shadertoy-style GLSL files into Flutter `runtime_effect` shaders, plus optional JSON property files for editor-style controls.

## Platform setup

Declare every shader under `flutter.shaders` in your `pubspec.yaml`. Raw GLSL source is not loaded at runtime.

```yaml
flutter:
  shaders:
    - assets/generated_shaders/2d_cloud.frag
  assets:
    - assets/generated_properties/
```

Notes:

- Only `float` and `sampler2D` uniforms are supported.
- On Flutter Web, sampler behavior can vary by shader and backend. Test converted shaders on every target platform.

## Usage samples

### Render a shader

```dart
import 'package:material_ui/material_ui.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

class ShaderScreen extends StatefulWidget {
  const ShaderScreen({super.key});

  @override
  State<ShaderScreen> createState() => _ShaderScreenState();
}

class _ShaderScreenState extends State<ShaderScreen> {
  static const _shader = 'assets/generated_shaders/2d_cloud.frag';
  ShaderUniformBindings _bindings = const ShaderUniformBindings();

  @override
  void initState() {
    super.initState();
    _loadBindings();
  }

  Future<void> _loadBindings() async {
    final bindings = await readShaderUniformsFromAsset(_shader);
    if (!mounted) return;
    setState(() => _bindings = bindings);
  }

  @override
  Widget build(BuildContext context) {
    final uniforms = ShaderUniformsBuilder()
        .setTime(1.2)
        .setResolution(1080, 1920)
        .addFloat('intensity', 0.8)
        .build();

    return RomanticShaderWidget(
      shaderAssetPath: _shader,
      uniformBindings: _bindings,
      uniforms: uniforms,
      fallbackColor: Colors.black,
    );
  }
}
```

See `example/` for a full demo with several shaders and live controls.

### Convert GLSL with the CLI

```bash
dart run romantic_shader_widget:shader_converter   --input <file-or-dir>   --output-dir <dir>   [--properties-dir <dir>]   [--map <sourceA:targetA,sourceB:targetB>]   [--overwrite]   [--dry-run]   [--no-mobile-compat]
```

Or activate it globally:

```bash
dart pub global activate romantic_shader_widget
shader_converter --help
```

Exit codes: `0` success, `1` one or more files failed, `2` input missing or no GLSL found, `64` usage error.

The converter injects `#include <flutter/runtime_effect.glsl>`, `precision highp float;` and `out vec4 fragColor;`, rewrites `gl_FragCoord` / `gl_FragColor`, wraps `mainImage` shaders in `main()`, and adds the standard uniforms when missing (`iTime`, `iResolutionX`, `iResolutionY`, `iMouseX`, `iMouseY`, `viewportScale`).

Not supported: multi-pass Shadertoy pipelines, vertex/geometry/compute shaders, `textureLod`, `texelFetch`, and legacy `varying` patterns.

### JSON property file

Generated property files describe float uniforms and samplers:

```json
{
  "exposure": { "defaultValue": 1.0, "min": 0.0, "max": 4.0 },
  "iChannel0": { "type": "sampler2D" }
}
```

## Ready-made shaders

A collection of converted shaders with previews, authors and licenses is available in [romantic_project_shader_files](https://github.com/minhhung2556/romantic_project_shader_files). Download the `.frag` files you need and declare them under `flutter: shaders:`. Most of them are CC BY-NC-SA, so check each license before you use one.

## Customization

### RomanticShaderWidget

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `shaderAssetPath` | `String` | required | Asset path of the compiled `.frag` shader. |
| `uniformBindings` | `ShaderUniformBindings` | required | Uniform name-to-index bindings of the shader. |
| `uniforms` | `ShaderUniforms` | `ShaderUniforms()` | Custom float and texture uniforms. |
| `child` | `Widget?` | `null` | Widget drawn on top of the shader. |
| `fallbackColor` | `Color` | `Colors.transparent` | Background shown when the shader fails to load. |
| `enableGestureControls` | `bool` | `true` | Enables pan, zoom and mouse tracking. |
| `onGestureUpdate` | `Function?` | `null` | Called with `mouseX`, `mouseY`, `cameraOffsetX`, `cameraOffsetY`, `viewportScale`. |
| `mouseSensitivity` | `double` | `0.02` | Gesture sensitivity; higher is faster. |
| `animationDuration` | `Duration` | `Duration.zero` | Repeating animation duration; zero disables it. |
| `gestureThrottleDuration` | `Duration` | `16 ms` | Throttles gesture-driven state commits. |
| `renderScale` | `double` | `1.0` | Renders the shader into an offscreen image of `size * devicePixelRatio * renderScale` pixels and scales it up. Below 1.0 the GPU shades fewer pixels, which speeds up heavy shaders at the cost of detail. |
| `targetFrameRate` | `int?` | `null` | Caps how often the shader is repainted (frames per second) and snaps `iTime` to the same steps. `null` repaints on every frame. |
| `enableAdaptivePerformance` | `bool` | `false` | Adjusts render scale from frame timings. |
| `adaptiveFrameBudget` | `Duration` | `16 ms` | Frame budget for adaptive scaling. |
| `adaptiveMinRenderScale` | `double` | `0.5` | Lower bound for adaptive scaling. |
| `adaptiveAdjustmentInterval` | `Duration` | `500 ms` | Minimum interval between scale adjustments. |

### shader_converter options

| Option | Description |
| --- | --- |
| `--input` | Required. A `.glsl` file or a directory (searched recursively). |
| `--output-dir` | Required. Directory for the generated `.frag` files. |
| `--properties-dir` | Optional. Directory for JSON property files. |
| `--map` | Optional. Remap output basenames (`source:target`, repeatable or comma-separated). |
| `--overwrite` | Replace existing output files. |
| `--dry-run` | Validate and report issues without writing files. |
| `--no-mobile-compat` | Disable the mobile precision fallback wrapping for `highp`. |

## Development environment

- Flutter 3.50.1 (Dart 3.14.0) is used for development; the package requires Flutter `>=3.47.0` and Dart `^3.13.0`.
- Run `flutter doctor` to verify the toolchain, then `flutter analyze` and `flutter test` before submitting changes.
