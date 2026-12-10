
import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/widgets/shader_camera.dart';

void main() {
  group('ShaderCamera', () {
    test('reset applies initial zoom and offset', () {
      final camera = ShaderCamera()
        ..initialZoom = 2
        ..initialOffset = const Offset(3, -4)
        ..reset();
      expect(camera.zoom, 2);
      expect(camera.offsetX, 3);
      expect(camera.offsetY, -4);
      expect(camera.rotation, 0);
    });

    test('initial zoom is clamped to the limits', () {
      final camera = ShaderCamera()
        ..minZoom = 0.5
        ..maxZoom = 3
        ..initialZoom = 9
        ..reset();
      expect(camera.zoom, 3);
    });

    test('pan moves opposite to the drag and can be inverted', () {
      final camera = ShaderCamera()..panSensitivity = 0.1;
      camera.beginGesture();
      camera.updateGesture(
        scale: 1,
        focalDelta: const Offset(10, 20),
        rotationDelta: 0,
      );
      expect(camera.offsetX, closeTo(-1, 1e-9));
      expect(camera.offsetY, closeTo(-2, 1e-9));

      final inverted = ShaderCamera()
        ..panSensitivity = 0.1
        ..invertPan = true;
      inverted.beginGesture();
      inverted.updateGesture(
        scale: 1,
        focalDelta: const Offset(10, 20),
        rotationDelta: 0,
      );
      expect(inverted.offsetX, closeTo(1, 1e-9));
      expect(inverted.offsetY, closeTo(2, 1e-9));
    });

    test('pan can be disabled', () {
      final camera = ShaderCamera()..enablePan = false;
      camera.beginGesture();
      final changed = camera.updateGesture(
        scale: 1,
        focalDelta: const Offset(10, 10),
        rotationDelta: 0,
      );
      expect(changed, isFalse);
      expect(camera.offsetX, 0);
    });

    test('pinch zoom is relative to the gesture start and clamped', () {
      final camera = ShaderCamera()
        ..maxZoom = 4
        ..zoom = 2;
      camera.beginGesture();
      camera.updateGesture(
        scale: 1.5,
        focalDelta: Offset.zero,
        rotationDelta: 0,
      );
      expect(camera.zoom, closeTo(3, 1e-9));
      camera.updateGesture(scale: 5, focalDelta: Offset.zero, rotationDelta: 0);
      expect(camera.zoom, 4);
    });

    test('small scale changes are ignored', () {
      final camera = ShaderCamera();
      camera.beginGesture();
      camera.updateGesture(
        scale: 1.005,
        focalDelta: Offset.zero,
        rotationDelta: 0,
      );
      expect(camera.zoom, 1);
    });

    test('zoom can be disabled for pinch and wheel', () {
      final camera = ShaderCamera()..enableZoom = false;
      camera.beginGesture();
      camera.updateGesture(scale: 2, focalDelta: Offset.zero, rotationDelta: 0);
      expect(camera.zoom, 1);
      expect(camera.scrollZoom(10), isFalse);
      expect(camera.zoom, 1);
    });

    test('rotation accumulates from the gesture start', () {
      final camera = ShaderCamera()..rotation = 1;
      camera.beginGesture();
      camera.updateGesture(
        scale: 1,
        focalDelta: Offset.zero,
        rotationDelta: 0.5,
      );
      expect(camera.rotation, closeTo(1.5, 1e-9));
    });

    test('scroll zoom uses the configured step and limits', () {
      final camera = ShaderCamera()
        ..scrollZoomStep = 0.25
        ..maxZoom = 1.2;
      expect(camera.scrollZoom(-1), isTrue);
      expect(camera.zoom, closeTo(1.2, 1e-9));
      expect(camera.scrollZoom(1), isTrue);
      expect(camera.zoom, closeTo(0.9, 1e-9));
    });

    test('default scroll step keeps the previous 0.9 and 1.1 factors', () {
      final camera = ShaderCamera();
      camera.scrollZoom(1);
      expect(camera.zoom, closeTo(0.9, 1e-9));
      camera.zoom = 1;
      camera.scrollZoom(-1);
      expect(camera.zoom, closeTo(1.1, 1e-9));
    });

    test('set clamps zoom and replaces the offset', () {
      final camera = ShaderCamera()..maxZoom = 2;
      camera.set(newZoom: 5, newOffset: const Offset(1, 2));
      expect(camera.zoom, 2);
      expect(camera.offsetX, 1);
      expect(camera.offsetY, 2);
    });
  });
}
