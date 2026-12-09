import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

Future<ui.Image> createSolidImage({int size = 2}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final paint = ui.Paint()..color = const ui.Color(0xFF000000);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    paint,
  );
  final picture = recorder.endRecording();
  return picture.toImage(size, size);
}

void main() {
  group('ShaderUniformsBuilder', () {
    test('float mutations increment version only on changes', () {
      final builder = ShaderUniformsBuilder();

      builder.addFloat('iTime', 1.0);
      expect(builder.build().version, 1);

      builder.addFloat('iTime', 1.0);
      expect(builder.build().version, 1);

      builder.addFloat('iTime', 2.0);
      expect(builder.build().version, 2);
    });

    test('removeFloat increments version only when key exists', () {
      final builder = ShaderUniformsBuilder();

      builder.addFloat('iMouseX', 100.0);
      expect(builder.build().version, 1);

      builder.removeFloat('missing');
      expect(builder.build().version, 1);

      builder.removeFloat('iMouseX');
      expect(builder.build().version, 2);
    });

    testWidgets('texture mutations increment version only on changes', (
      tester,
    ) async {
      final builder = ShaderUniformsBuilder();
      final imageA = await createSolidImage();
      final imageB = await createSolidImage();
      addTearDown(() {
        imageA.dispose();
        imageB.dispose();
      });

      builder.addTextures({'iChannel0': imageA});
      expect(builder.build().version, 1);

      builder.addTextures({'iChannel0': imageA});
      expect(builder.build().version, 1);

      builder.addTextures({'iChannel0': imageB});
      expect(builder.build().version, 2);

      builder.removeTexture('missing');
      expect(builder.build().version, 2);

      builder.removeTexture('iChannel0');
      expect(builder.build().version, 3);
    });
  });
}
