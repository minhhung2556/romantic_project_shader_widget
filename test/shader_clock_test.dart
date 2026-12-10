import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/widgets/shader_clock.dart';

void main() {
  group('ShaderClock', () {
    late int micros;

    ShaderClock build({double initialTime = 0}) => ShaderClock(
      initialTime: initialTime,
      elapsedMicroseconds: () => micros,
    );

    setUp(() => micros = 0);

    test('advances in real time by default', () {
      final clock = build();
      micros = 2500000;
      expect(clock.seconds(), closeTo(2.5, 1e-9));
    });

    test('starts from the initial time', () {
      final clock = build(initialTime: 10);
      micros = 1000000;
      expect(clock.seconds(), closeTo(11, 1e-9));
    });

    test('time scale multiplies the speed', () {
      final clock = build()..timeScale = 2;
      micros = 1000000;
      expect(clock.seconds(), closeTo(2, 1e-9));
    });

    test('changing the scale does not rewrite the past', () {
      final clock = build();
      micros = 1000000;
      clock.timeScale = 3;
      micros = 2000000;
      expect(clock.seconds(), closeTo(4, 1e-9));
    });

    test('pausing stops time and resuming does not jump', () {
      final clock = build();
      micros = 1000000;
      clock.paused = true;
      micros = 5000000;
      expect(clock.seconds(), closeTo(1, 1e-9));
      clock.paused = false;
      micros = 6000000;
      expect(clock.seconds(), closeTo(2, 1e-9));
    });

    test('reset returns to the initial time', () {
      final clock = build(initialTime: 3);
      micros = 4000000;
      clock.reset();
      expect(clock.seconds(), closeTo(3, 1e-9));
      micros = 5000000;
      expect(clock.seconds(), closeTo(4, 1e-9));
    });

    test('frame rate snaps time down to a frame step', () {
      final clock = build();
      micros = 1010000; // 1.01 s
      expect(clock.seconds(frameRate: 10), closeTo(1.0, 1e-9));
      micros = 1190000;
      expect(clock.seconds(frameRate: 10), closeTo(1.1, 1e-9));
    });

    test('non-positive frame rate is ignored', () {
      final clock = build();
      micros = 1234567;
      expect(clock.seconds(frameRate: 0), closeTo(1.234567, 1e-9));
      expect(clock.seconds(frameRate: -5), closeTo(1.234567, 1e-9));
    });
  });
}
