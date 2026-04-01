import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const convertedShaderAssets = <String>[
    'assets/generated_shaders/2d_cloud.frag',
    'assets/generated_shaders/fractal_thing.frag',
    'assets/generated_shaders/liquid_glass.frag',
  ];

  testWidgets('all converter outputs compile as Flutter FragmentProgram assets',
      (tester) async {
    for (final shaderAsset in convertedShaderAssets) {
      final program = await ui.FragmentProgram.fromAsset(shaderAsset);
      expect(program, isNotNull, reason: 'Failed to compile $shaderAsset');
    }
  });
}
