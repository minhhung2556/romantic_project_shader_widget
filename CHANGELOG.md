# Changelog

## 2.1.0

### Changed

*   `renderScale` now renders the shader into an offscreen image of `size * devicePixelRatio * renderScale` pixels and scales it up. Previously it only scaled the widget, so the GPU still shaded every pixel and the frame rate did not improve. `iResolution` is the offscreen size and pointer coordinates are scaled to match.
*   `targetFrameRate` now limits how often the shader is repainted, in addition to snapping `iTime`.

*   The gesture overlay now uses `HitTestBehavior.translucent`, so pan and pointer input reaches it even though its child has no size of its own.

### Tests

*   Add tests for the frame-rate limiter.

### Documentation

*   Describe the new `renderScale` and `targetFrameRate` behavior.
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
