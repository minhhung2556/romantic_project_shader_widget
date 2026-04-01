import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const convertedShaderAssets = <String>[
    'assets/generated_shaders/2d_cloud.frag',
    'assets/generated_shaders/fractal_thing.frag',
    'assets/generated_shaders/liquid_glass.frag',
  ];

  test('all converter outputs compile as Flutter FragmentProgram assets',
      () async {
    final failures = <String>[];

    for (final shaderAsset in convertedShaderAssets) {
      try {
        final program = await ui.FragmentProgram.fromAsset(shaderAsset);
        expect(program, isNotNull);
      } catch (e) {
        failures.add('$shaderAsset -> $e');
      }
    }

    if (failures.isNotEmpty) {
      fail('Shader compile failures:\n${failures.join('\n')}');
    }
  });
}
