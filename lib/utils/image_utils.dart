import 'dart:ui' as ui;
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Result wrapper for asynchronous image loading.
class ImageLoadResult {
  /// Decoded image when loading succeeds.
  final ui.Image? image;

  /// Captured error when loading fails.
  final Object? error;

  /// Stack trace captured for [error].
  final StackTrace? stackTrace;

  /// Returns `true` when [error] is present.
  bool get hasError => error != null;

  /// Returns `true` when [image] is present.
  bool get isSuccess => image != null;

  const ImageLoadResult({this.image, this.error, this.stackTrace});
}

/// Loads and decodes an image asset for sampler uniforms.
Future<ImageLoadResult> loadImageAsset(String assetPath) async {
  try {
    final ByteData data = await rootBundle.load(assetPath);
    final Uint8List bytes = data.buffer.asUint8List();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return ImageLoadResult(image: frame.image);
  } on FlutterError catch (e, stack) {
    debugPrint('loadImageAsset error: $assetPath: $e');
    return ImageLoadResult(error: e, stackTrace: stack);
  } catch (e, stackTrace) {
    debugPrint('loadImageAsset error: $assetPath: $e');
    debugPrintStack(stackTrace: stackTrace);
    return ImageLoadResult(error: e, stackTrace: stackTrace);
  }
}

/// Loads and decodes an image from [url] for sampler uniforms.
Future<ImageLoadResult> loadImageNetwork(String url) async {
  try {
    final uri = Uri.parse(url);
    final response = await http.get(uri).timeout(
      const Duration(seconds: 30),
      onTimeout: () => throw TimeoutException('Network request timeout'),
    );
    if (response.statusCode == 200) {
      final Uint8List bytes = response.bodyBytes;
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return ImageLoadResult(image: frame.image);
    }
    final error = Exception('HTTP ${response.statusCode}');
    debugPrint('loadImageNetwork error: $url: $error');
    return ImageLoadResult(error: error);
  } on TimeoutException catch (e, stack) {
    debugPrint('loadImageNetwork timeout: $url: $e');
    return ImageLoadResult(error: e, stackTrace: stack);
  } catch (e, stackTrace) {
    debugPrint('loadImageNetwork error: $url: $e');
    debugPrintStack(stackTrace: stackTrace);
    return ImageLoadResult(error: e, stackTrace: stackTrace);
  }
}
