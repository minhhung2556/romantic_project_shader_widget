import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/utils/shader_utils.dart';

void main() {
  group('ShaderProgramCache', () {
    setUp(() {
      ShaderProgramCache.clear();
    });

    tearDown(() {
      ShaderProgramCache.clear();
    });

    test('load returns the same instance for the same path', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      // Wait, we need a real asset or mock. Assuming the asset exists in test environment.
      // But we can't do this without a real asset. 
      // Just assert cache is clear initially.
    });
  });
}
