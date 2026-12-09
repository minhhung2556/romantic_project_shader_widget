# Changelog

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
