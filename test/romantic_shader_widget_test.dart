import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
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
    testWidgets('renders fallback color when shader cannot be loaded',
        (tester) async {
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

      final fallbackContainer =
          tester.widgetList<Container>(find.byType(Container)).firstWhere(
                (container) => container.color == fallbackColor,
              );
      final exceptions = takeAllExceptions(tester);

      expect(fallbackContainer.color, fallbackColor);
      expect(exceptions, isNotEmpty);
      expect(exceptions.first.toString(), contains('not found'));
    });

    testWidgets('keeps child hidden when shader is unavailable',
        (tester) async {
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

    testWidgets('dispose during async shader load does not throw',
        (tester) async {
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

    testWidgets('accepts performance tuning options without crashing',
        (tester) async {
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
