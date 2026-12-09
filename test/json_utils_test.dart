import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:romantic_shader_widget/romantic_shader_widget.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockAssets(Map<String, String> assets) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final value = assets[key];
          if (value == null) return null;
          return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
        });
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  group('loadJsonAsset', () {
    test('returns the decoded map for a valid asset', () async {
      mockAssets({'a.json': '{"iTime": {"value": 1}}'});
      final result = await loadJsonAsset('a.json');
      expect(result['iTime'], isA<Map<String, dynamic>>());
    });

    test('returns an empty map when the asset is missing', () async {
      mockAssets({});
      expect(await loadJsonAsset('missing.json'), isEmpty);
    });

    test('returns an empty map when the asset is not valid JSON', () async {
      mockAssets({'bad.json': 'not json'});
      expect(await loadJsonAsset('bad.json'), isEmpty);
    });
  });

  group('loadJsonNetwork', () {
    Future<Map<String, dynamic>> run(
      Future<http.Response> Function(http.Request) handler,
    ) {
      return http.runWithClient(
        () => loadJsonNetwork('https://example.com/a.json'),
        () => MockClient(handler),
      );
    }

    test('returns the decoded map on HTTP 200', () async {
      final result = await run((_) async => http.Response('{"a": 1}', 200));
      expect(result, {'a': 1});
    });

    test('returns an empty map on non-200 status', () async {
      expect(await run((_) async => http.Response('nope', 404)), isEmpty);
    });

    test('returns an empty map on malformed JSON', () async {
      expect(await run((_) async => http.Response('{oops', 200)), isEmpty);
    });

    test('returns an empty map when the request throws', () async {
      expect(await run((_) async => throw Exception('offline')), isEmpty);
    });
  });
}
