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

Control it from code:

```dart
final controller = RomanticShaderController();

RomanticShaderWidget(
  shaderAssetPath: _shader,
  uniformBindings: _bindings,
  controller: controller,
  initialZoom: 2,
  maxZoom: 6,
  resetOnDoubleTap: true,
  pauseWhenInactive: true,
);

// Later, for example from a button:
controller.pause();
controller.setCamera(zoom: 3, offset: const Offset(1, 0));
controller.resetCamera();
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

Every option has a default that keeps the previous behavior.

**Shader and content**

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `shaderAssetPath` | `String` | required | Asset path of the compiled `.frag` shader. |
| `uniformBindings` | `ShaderUniformBindings` | required | Uniform name-to-index bindings of the shader. |
| `uniforms` | `ShaderUniforms` | `ShaderUniforms()` | Custom float and texture uniforms. |
| `uniformNames` | `ShaderUniformNames` | defaults | Names of the built-in uniforms (`iTime`, `iResolutionX`, `iMouseX`, ...). Override the ones your shader names differently. |
| `strictUniforms` | `bool` | `false` | A binding without a value is reported as an error and `fallbackColor` is painted. When `false`, it is logged once in debug mode. |
| `child` | `Widget?` | `null` | Widget drawn on top of the shader. |
| `controller` | `RomanticShaderController?` | `null` | Controls the widget from code. |

**Loading and errors**

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `fallbackColor` | `Color` | `Colors.transparent` | Background shown while loading or when loading fails. |
| `loadingBuilder` | `Widget Function(BuildContext)?` | `null` | Content shown while the shader loads. |
| `errorBuilder` | `Widget Function(BuildContext, Object, StackTrace)?` | `null` | Content shown when the shader fails to load. |
| `onLoaded` | `VoidCallback?` | `null` | Called when the shader is ready. |
| `onError` | `void Function(Object, StackTrace)?` | `null` | Called when loading fails. |

**Time and animation**

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `animationDuration` | `Duration` | `Duration.zero` | A value above zero repaints the shader on every frame; zero keeps it static until a gesture or rebuild. The duration itself does not change `iTime`. |
| `timeScale` | `double` | `1.0` | Speed of `iTime` (`0.5` is half speed). |
| `initialTime` | `double` | `0.0` | Value of `iTime` at start and after `resetTime`. |
| `paused` | `bool` | `false` | Stops `iTime` and animation; the last frame stays visible. |
| `pauseWhenInactive` | `bool` | `false` | Also pauses while the app is in the background. Time never jumps after resuming. |
| `targetFrameRate` | `int?` | `null` | Caps how often the shader is repainted (frames per second) and snaps `iTime` to the same steps. `null` repaints on every frame. |

**Gestures and camera**

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `enableGestureControls` | `bool` | `true` | Master switch. When `false`, the shader receives zero pointer and camera values. |
| `enablePan` | `bool` | `true` | Drag moves the camera offset. |
| `enableZoom` | `bool` | `true` | Pinch and mouse wheel change the zoom. |
| `enableScrollZoom` | `bool` | `true` | Mouse wheel zoom (needs `enableZoom`). |
| `enableHover` | `bool` | `true` | Tracks the hovering mouse pointer. |
| `mouseSensitivity` | `double` | `0.02` | Pan speed when `panSensitivity` is `null`. |
| `panSensitivity` | `double?` | `null` | Pan speed; higher is faster. |
| `invertPan` | `bool` | `false` | Reverses the pan direction. |
| `minZoom` / `maxZoom` | `double` | `0.1` / `10.0` | Zoom limits. |
| `initialZoom` | `double` | `1.0` | Zoom at start and after a reset. |
| `initialCameraOffset` | `Offset` | `Offset.zero` | Camera offset at start and after a reset. |
| `scrollZoomStep` | `double` | `0.1` | Fraction added or removed per mouse wheel step. |
| `resetOnDoubleTap` | `bool` | `false` | Double tap restores zoom, offset and rotation. |
| `onTap` / `onDoubleTap` | `VoidCallback?` | `null` | Tap callbacks. |
| `onGestureUpdate` | `Function?` | `null` | Called with `mouseX`, `mouseY`, `cameraOffsetX`, `cameraOffsetY`, `viewportScale`. |
| `onRotationUpdate` | `ValueChanged<double>?` | `null` | Accumulated two-finger rotation in radians. Not sent to the shader. |
| `gestureThrottleDuration` | `Duration` | `16 ms` | Throttles gesture-driven state commits. |

**Rendering and performance**

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `renderScale` | `double` | `1.0` | Renders the shader into an offscreen image of `size * devicePixelRatio * renderScale` pixels and scales it up. Below 1.0 the GPU shades fewer pixels, which speeds up heavy shaders at the cost of detail. |
| `maxRenderScale` | `double` | `1.0` | Upper limit of `renderScale` (up to 4.0). Raise it to supersample. |
| `maxRenderPixels` | `int?` | `null` | Upper limit of the offscreen image size (width times height). `null` means no limit. |
| `filterQuality` | `FilterQuality` | `low` | Sampling quality when the offscreen image is scaled. |
| `enableAdaptivePerformance` | `bool` | `false` | Adjusts render scale from frame timings. |
| `adaptiveConfig` | `AdaptivePerformanceConfig?` | `null` | Full tuning (budget, minimum scale, interval, steps, thresholds). Replaces the three options below. |
| `adaptiveFrameBudget` | `Duration` | `16 ms` | Frame budget for adaptive scaling. |
| `adaptiveMinRenderScale` | `double` | `0.5` | Lower bound for adaptive scaling. |
| `adaptiveAdjustmentInterval` | `Duration` | `500 ms` | Minimum interval between scale adjustments. |

### RomanticShaderController

| Member | Description |
| --- | --- |
| `pause()` / `resume()` / `isPaused` | Stops or restarts `iTime`. |
| `resetTime()` | Sets `iTime` back to `initialTime`. |
| `resetCamera()` | Restores the initial zoom, offset and rotation. |
| `setCamera({zoom, offset})` | Sets zoom (clamped to the limits) and/or camera offset. |
| `setMouse(x, y)` | Sets the pointer position in logical pixels. |
| `zoom`, `cameraOffset`, `mouse`, `time`, `isAttached` | Current values. |

### AdaptivePerformanceConfig

| Name | Default | Description |
| --- | --- | --- |
| `frameBudget` | `16 ms` | Target frame time. |
| `minRenderScale` | `0.5` | Lowest scale adaptive scaling may reach. |
| `adjustmentInterval` | `500 ms` | Minimum interval between adjustments. |
| `downStep` / `upStep` | `0.1` / `0.05` | Scale removed or added per adjustment. |
| `downThreshold` / `upThreshold` | `1.1` / `0.75` | Average frame time (times the budget) above which the scale drops, or below which it rises. |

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
