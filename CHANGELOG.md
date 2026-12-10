# Changelog

## 2.1.0

### Added

*   `RomanticShaderController`: `pause`, `resume`, `resetTime`, `resetCamera`, `setCamera`, `setMouse`, and read-only `zoom`, `cameraOffset`, `mouse`, `time`.
*   Time options: `timeScale`, `initialTime`, `paused`, `pauseWhenInactive`. Pausing never makes `iTime` jump, including when a `TickerMode` is disabled.
*   Camera options: `minZoom`, `maxZoom`, `initialZoom`, `initialCameraOffset`, `scrollZoomStep`, `panSensitivity`, `invertPan`.
*   Gesture switches: `enablePan`, `enableZoom`, `enableScrollZoom`, `enableHover`, plus `onTap`, `onDoubleTap`, `resetOnDoubleTap` and `onRotationUpdate`.
*   Rendering options: `maxRenderScale` (supersampling up to 4.0), `maxRenderPixels` and `filterQuality`.
*   Loading and error handling: `loadingBuilder`, `errorBuilder`, `onLoaded`, `onError`.
*   `AdaptivePerformanceConfig` and the `adaptiveConfig` option to tune the step sizes and thresholds of adaptive scaling.
*   `ShaderUniformNames` and the `uniformNames` option to rename the built-in uniforms.
*   `strictUniforms` to report bindings that have no value as errors.

### Changed

*   `renderScale` now renders the shader into an offscreen image of `size * devicePixelRatio * renderScale` pixels and scales it up. Previously it only scaled the widget, so the GPU still shaded every pixel and the frame rate did not improve. `iResolution` is the offscreen size and pointer coordinates are scaled to match.
*   `targetFrameRate` now limits how often the shader is repainted, in addition to snapping `iTime`.
*   The gesture overlay now uses `HitTestBehavior.translucent`, so pan and pointer input reaches it even though its child has no size of its own.

### Tests

*   Add tests for the frame-rate limiter, the shader clock, the camera, the controller, `ShaderUniformNames` and `AdaptivePerformanceConfig`.

### Documentation

*   Describe the new `renderScale` and `targetFrameRate` behavior, and document every option in tables grouped by purpose.
*   Link to the collection of ready-made shaders.

## 2.0.0

### Breaking

*   Raise minimum SDK to Dart `^3.13.0` and Flutter `>=3.47.0`.
*   Migrate from the deprecated `package:flutter/material.dart` to `package:material_ui/material_ui.dart` (new dependency: `material_ui`).

### Tests

*   Add tests for the JSON and image loaders, `ShaderUniforms` and the `ShaderUniformsBuilder` extension helpers.

### Documentation

*   Rewrite README with demo, platform setup, usage samples and customization tables.

### Example

*   Migrate to `material_ui` and rename the demo to "Romantic Shader Widget Demo".
*   Upgrade Android build: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20.
*   Remove a stale duplicate `MainActivity.kt`.

## 1.0.0

*   Initial release of the romantic_shader_widget.
