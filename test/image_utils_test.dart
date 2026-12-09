import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

// 1x1 transparent PNG.
final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  group('loadImageAsset', () {
    testWidgets('decodes a bundled image', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            return ByteData.sublistView(_png);
          });
      final result = await tester.runAsync(
        () => loadImageAsset('assets/pixel.png'),
      );
      expect(result!.isSuccess, isTrue);
      expect(result.hasError, isFalse);
      expect(result.image!.width, 1);
    });

    testWidgets('reports an error when the asset is missing', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async => null);
      final result = await tester.runAsync(
        () => loadImageAsset('assets/none.png'),
      );
      expect(result!.isSuccess, isFalse);
      expect(result.hasError, isTrue);
    });
  });

  group('loadImageNetwork', () {
    Future<ImageLoadResult?> run(
      WidgetTester tester,
      Future<http.Response> Function(http.Request) handler,
    ) {
      return tester.runAsync(
        () => http.runWithClient(
          () => loadImageNetwork('https://example.com/a.png'),
          () => MockClient(handler),
        ),
      );
    }

    testWidgets('decodes an image on HTTP 200', (tester) async {
      final result = await run(
        tester,
        (_) async => http.Response.bytes(_png, 200),
      );
      expect(result!.isSuccess, isTrue);
    });

    testWidgets('reports an error on non-200 status', (tester) async {
      final result = await run(tester, (_) async => http.Response('', 500));
      expect(result!.isSuccess, isFalse);
      expect(result.hasError, isTrue);
    });

    testWidgets('reports an error when bytes are not an image', (tester) async {
      final result = await run(tester, (_) async => http.Response('x', 200));
      expect(result!.hasError, isTrue);
    });
  });
}
