import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/widgets/frame_gate.dart';

class _Source extends ChangeNotifier {
  void tick() => notifyListeners();
}

void main() {
  group('FrameGate', () {
    late _Source source;
    late int micros;
    late int notifications;

    FrameGate buildGate({int? fps}) {
      final gate = FrameGate(source, elapsedMicroseconds: () => micros)
        ..targetFrameRate = fps;
      gate.addListener(() => notifications++);
      return gate;
    }

    setUp(() {
      source = _Source();
      micros = 0;
      notifications = 0;
    });

    test('forwards every tick when there is no cap', () {
      final gate = buildGate();
      for (var i = 0; i < 10; i++) {
        micros += 4000;
        source.tick();
      }
      expect(notifications, 10);
      gate.dispose();
    });

    test('drops ticks that arrive faster than the target frame rate', () {
      final gate = buildGate(fps: 30);
      // 60 ticks per second for one second, expect about 30 notifications.
      for (var i = 0; i < 60; i++) {
        micros += 16667;
        source.tick();
      }
      expect(notifications, inInclusiveRange(28, 32));
      gate.dispose();
    });

    test('does not halve the rate because of small timing jitter', () {
      final gate = buildGate(fps: 30);
      // Ticks every 31 ms (slightly early for a 33.3 ms interval).
      for (var i = 0; i < 30; i++) {
        micros += 31000;
        source.tick();
      }
      expect(notifications, 30);
      gate.dispose();
    });

    test('treats a non-positive frame rate as no cap', () {
      final gate = buildGate(fps: 0);
      for (var i = 0; i < 5; i++) {
        micros += 1000;
        source.tick();
      }
      expect(notifications, 5);
      gate.dispose();
    });

    test('target frame rate can change at runtime', () {
      final gate = buildGate(fps: 10);
      micros += 16667;
      source.tick();
      expect(notifications, 0);
      gate.targetFrameRate = null;
      micros += 1000;
      source.tick();
      expect(notifications, 1);
      gate.dispose();
    });

    test('stops forwarding after dispose', () {
      final gate = buildGate();
      gate.dispose();
      micros += 20000;
      source.tick();
      expect(notifications, 0);
    });
  });
}
