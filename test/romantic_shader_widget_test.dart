import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  configurationTests();
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      home: Scaffold(body: SizedBox(width: 240, height: 160, child: child)),
    );
  }

  List<Object> takeAllExceptions(WidgetTester tester) {
    final exceptions = <Object>[];
    Object? exception;
    while ((exception = tester.takeException()) != null) {
      exceptions.add(exception!);
    }
    return exceptions;
  }

  group('RomanticShaderWidget critical paths', () {
    testWidgets('renders fallback color when shader cannot be loaded', (
      tester,
    ) async {
      const fallbackColor = Colors.red;

      await tester.pumpWidget(
        buildTestApp(
          const RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/does_not_exist.frag',
            fallbackColor: fallbackColor,
            uniformBindings: ShaderUniformBindings(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final fallbackContainer = tester
          .widgetList<Container>(find.byType(Container))
          .firstWhere((container) => container.color == fallbackColor);
      final exceptions = takeAllExceptions(tester);

      expect(fallbackContainer.color, fallbackColor);
      expect(exceptions, isNotEmpty);
      expect(exceptions.first.toString(), contains('not found'));
    });

    testWidgets('keeps child hidden when shader is unavailable', (
      tester,
    ) async {
      const childText = 'Overlay child';

      await tester.pumpWidget(
        buildTestApp(
          const RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: ShaderUniformBindings(),
            child: Text(childText),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final exceptions = takeAllExceptions(tester);

      expect(find.text(childText), findsNothing);
      expect(exceptions, isNotEmpty);
      expect(exceptions.first.toString(), contains('not found'));
    });

    testWidgets('dispose during async shader load does not throw', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          const RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: ShaderUniformBindings(),
          ),
        ),
      );

      // Unmount immediately while shader loading is still in flight.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();

      final exceptions = takeAllExceptions(tester);

      expect(exceptions, isNotEmpty);
      expect(exceptions.first.toString(), contains('not found'));
    });

    testWidgets('accepts performance tuning options without crashing', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          const RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: ShaderUniformBindings(),
            renderScale: 0.65,
            targetFrameRate: 30,
            gestureThrottleDuration: Duration(milliseconds: 8),
            enableAdaptivePerformance: true,
            adaptiveFrameBudget: Duration(milliseconds: 20),
            adaptiveMinRenderScale: 0.4,
            adaptiveAdjustmentInterval: Duration(milliseconds: 300),
          ),
        ),
      );

      await tester.pumpAndSettle();
      final exceptions = takeAllExceptions(tester);

      expect(find.byType(RomanticShaderWidget), findsOneWidget);
      expect(exceptions, isNotEmpty);
      expect(exceptions.first.toString(), contains('not found'));
    });
  });
}

// Tests for the configuration added in 2.1.0 that do not need a compiled
// shader: loading and error states, callbacks and the controller.
void configurationTests() {
  Widget buildApp(Widget child) => MaterialApp(
    home: Scaffold(body: SizedBox(width: 240, height: 160, child: child)),
  );

  void drainExceptions(WidgetTester tester) {
    while (tester.takeException() != null) {}
  }

  group('RomanticShaderWidget configuration', () {
    testWidgets('loadingBuilder is shown while loading', (tester) async {
      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            loadingBuilder: (_) => const Text('loading'),
          ),
        ),
      );
      expect(find.text('loading'), findsOneWidget);
      await tester.pumpAndSettle();
      drainExceptions(tester);
      expect(find.text('loading'), findsNothing);
    });

    testWidgets('errorBuilder and onError are used when loading fails', (
      tester,
    ) async {
      Object? reported;
      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            onError: (error, stackTrace) => reported = error,
            errorBuilder: (_, error, _) => const Text('failed'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      drainExceptions(tester);
      expect(find.text('failed'), findsOneWidget);
      expect(reported, isNotNull);
    });

    testWidgets('controller reads and writes camera state', (tester) async {
      final controller = RomanticShaderController();
      addTearDown(controller.dispose);
      expect(controller.isAttached, isFalse);

      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            controller: controller,
            initialZoom: 2,
            maxZoom: 4,
            initialCameraOffset: const Offset(1, 1),
          ),
        ),
      );
      drainExceptions(tester);

      expect(controller.isAttached, isTrue);
      expect(controller.zoom, 2);
      expect(controller.cameraOffset, const Offset(1, 1));

      controller.setCamera(zoom: 9, offset: const Offset(5, 6));
      await tester.pump();
      expect(controller.zoom, 4);
      expect(controller.cameraOffset, const Offset(5, 6));

      controller.setMouse(10, 20);
      await tester.pump();
      expect(controller.mouse, const Offset(10, 20));

      controller.resetCamera();
      await tester.pump();
      expect(controller.zoom, 2);
      expect(controller.cameraOffset, const Offset(1, 1));
    });

    testWidgets('controller pause and time reset', (tester) async {
      final controller = RomanticShaderController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            controller: controller,
            initialTime: 5,
          ),
        ),
      );
      drainExceptions(tester);

      expect(controller.time, greaterThanOrEqualTo(5));
      controller.pause();
      expect(controller.isPaused, isTrue);
      final frozen = controller.time;
      await tester.pump(const Duration(seconds: 2));
      expect(controller.time, frozen);

      controller.resume();
      expect(controller.isPaused, isFalse);

      controller.resetTime();
      expect(controller.time, closeTo(5, 0.5));
    });

    testWidgets('controller detaches when the widget is removed', (
      tester,
    ) async {
      final controller = RomanticShaderController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            controller: controller,
          ),
        ),
      );
      drainExceptions(tester);
      expect(controller.isAttached, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      drainExceptions(tester);
      expect(controller.isAttached, isFalse);
      expect(controller.zoom, 1.0);
    });

    testWidgets('accepts the new rendering and gesture options', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildApp(
          RomanticShaderWidget(
            shaderAssetPath: 'assets/shaders/missing_shader.frag',
            uniformBindings: const ShaderUniformBindings(),
            renderScale: 1.5,
            maxRenderScale: 2,
            maxRenderPixels: 500000,
            filterQuality: FilterQuality.high,
            timeScale: 0.5,
            paused: true,
            pauseWhenInactive: true,
            enablePan: false,
            enableZoom: false,
            enableHover: false,
            enableScrollZoom: false,
            invertPan: true,
            panSensitivity: 0.05,
            minZoom: 0.5,
            maxZoom: 3,
            scrollZoomStep: 0.2,
            resetOnDoubleTap: true,
            strictUniforms: true,
            uniformNames: const ShaderUniformNames(time: 'uTime'),
            adaptiveConfig: const AdaptivePerformanceConfig(downStep: 0.2),
            enableAdaptivePerformance: true,
            animationDuration: const Duration(seconds: 1),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      drainExceptions(tester);
      expect(find.byType(RomanticShaderWidget), findsOneWidget);
    });
  });
}
