import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Loads a JSON object from bundled assets.
///
/// Returns an empty map when loading or decoding fails.
Future<Map<String, dynamic>> loadJsonAsset(String path) async {
  try {
    final String jsonString = await rootBundle.loadString(path);
    return jsonDecode(jsonString) as Map<String, dynamic>;
  } on FlutterError catch (e) {
    debugPrint('loadJsonAsset error loading $path: $e');
    return <String, dynamic>{};
  } catch (e) {
    debugPrint('loadJsonAsset error decoding $path: $e');
    return <String, dynamic>{};
  }
}

/// Loads a JSON object from an HTTP endpoint.
///
/// Returns an empty map when request or decoding fails.
Future<Map<String, dynamic>> loadJsonNetwork(String url) async {
  try {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('HTTP ${response.statusCode}');
  } on FormatException catch (e) {
    debugPrint('loadJsonNetwork malformed JSON from $url: $e');
    return <String, dynamic>{};
  } catch (e) {
    debugPrint('loadJsonNetwork error from $url: $e');
    return <String, dynamic>{};
  }
}
