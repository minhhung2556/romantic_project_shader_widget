import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:romantic_shader_widget/cli/shader_converter_cli.dart';

void main() {
  group('runShaderConverterCli', () {
    test('prints usage with --help', () async {
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        const ['--help'],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(out.toString(), contains('Usage:'));
      expect(err.toString(), isEmpty);
    });

    test('fails with usage error when required args are missing', () async {
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        const ['--input', 'foo.glsl'],
        out: out,
        err: err,
      );

      expect(result.exitCode, 64);
      expect(err.toString(), contains('Missing required arguments'));
      expect(out.toString(), contains('Usage:'));
    });

    test('fails with usage error on malformed --map', () async {
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        const [
          '--input',
          'a.glsl',
          '--output-dir',
          'out',
          '--map',
          'invalidEntry',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 64);
      expect(err.toString(), contains('Invalid --map entry'));
      expect(out.toString(), contains('Usage:'));
    });

    test('fails with usage error on unknown flag', () async {
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        const ['--bogus-flag'],
        out: out,
        err: err,
      );

      expect(result.exitCode, 64);
      expect(err.toString(), contains('Could not find an option named'));
      expect(out.toString(), contains('Usage:'));
    });

    test('returns not found when input path does not exist', () async {
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        const [
          '--input',
          '/path/does/not/exist.glsl',
          '--output-dir',
          'out',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 2);
      expect(err.toString(), contains('Input path not found'));
    });

    test('converts shader and writes outputs', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/demo.glsl');
      await sourceFile.writeAsString('''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(800.0, 600.0);
  fragColor = vec4(uv, 0.0, 1.0);
}
''');

      final outDir = Directory('${tempDir.path}/generated_shaders');
      final propsDir = Directory('${tempDir.path}/generated_properties');
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          outDir.path,
          '--properties-dir',
          propsDir.path,
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(result.convertedCount, 1);
      expect(result.failedCount, 0);
      expect(File('${outDir.path}/demo.frag').existsSync(), isTrue);
      expect(File('${propsDir.path}/demo.json').existsSync(), isTrue);
      expect(out.toString(), contains('[OK]'));
      expect(err.toString(), isEmpty);
    });

    test('returns 2 when input directory has no glsl files', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final textFile = File('${tempDir.path}/note.txt');
      await textFile.writeAsString('no shader here');

      final out = StringBuffer();
      final err = StringBuffer();
      final result = await runShaderConverterCli(
        [
          '--input',
          tempDir.path,
          '--output-dir',
          '${tempDir.path}/generated',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 2);
      expect(err.toString(), contains('No .glsl files found'));
    });

    test('dry-run validates without writing outputs', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/demo.glsl');
      await sourceFile.writeAsString('''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(640.0, 360.0);
  fragColor = vec4(uv, 0.0, 1.0);
}
''');

      final outDirPath = '${tempDir.path}/generated_shaders';
      final propsDirPath = '${tempDir.path}/generated_properties';
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          outDirPath,
          '--properties-dir',
          propsDirPath,
          '--dry-run',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(result.convertedCount, 1);
      expect(Directory(outDirPath).existsSync(), isFalse);
      expect(Directory(propsDirPath).existsSync(), isFalse);
      expect(out.toString(), contains('Converted: 1'));
      expect(err.toString(), isEmpty);
    });

    test('skips existing output without overwrite', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/demo.glsl');
      await sourceFile.writeAsString('''
void main() {
  fragColor = vec4(1.0, 0.0, 0.0, 1.0);
}
''');

      final outDir = Directory('${tempDir.path}/generated_shaders')
        ..createSync(recursive: true);
      final existingTarget = File('${outDir.path}/demo.frag')
        ..writeAsStringSync('original-content');

      final out = StringBuffer();
      final err = StringBuffer();
      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          outDir.path,
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(result.skippedCount, 1);
      expect(result.convertedCount, 0);
      expect(existingTarget.readAsStringSync(), equals('original-content'));
      expect(out.toString(), contains('[SKIP]'));
      expect(err.toString(), isEmpty);
    });

    test('overwrites existing output when overwrite is enabled', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/demo.glsl');
      await sourceFile.writeAsString('''
void main() {
  vec2 uv = FlutterFragCoord().xy / vec2(200.0, 100.0);
  fragColor = vec4(uv, 0.0, 1.0);
}
''');

      final outDir = Directory('${tempDir.path}/generated_shaders')
        ..createSync(recursive: true);
      final existingTarget = File('${outDir.path}/demo.frag')
        ..writeAsStringSync('old');

      final out = StringBuffer();
      final err = StringBuffer();
      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          outDir.path,
          '--overwrite',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(result.skippedCount, 0);
      expect(result.convertedCount, 1);
      expect(existingTarget.readAsStringSync(), isNot(equals('old')));
      expect(out.toString(), contains('[OK]'));
      expect(err.toString(), isEmpty);
    });

    test('applies map rename to output basename', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/fire.glsl');
      await sourceFile.writeAsString('''
void main() {
  fragColor = vec4(1.0);
}
''');

      final outDir = Directory('${tempDir.path}/generated_shaders');
      final out = StringBuffer();
      final err = StringBuffer();

      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          outDir.path,
          '--map',
          'fire:flame',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 0);
      expect(File('${outDir.path}/flame.frag').existsSync(), isTrue);
      expect(File('${outDir.path}/fire.frag').existsSync(), isFalse);
      expect(err.toString(), isEmpty);
    });

    test('returns exit code 1 when conversion fails for one input', () async {
      final tempDir = await Directory.systemTemp.createTemp('shader_cli_test');
      addTearDown(() async {
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      });

      final sourceFile = File('${tempDir.path}/empty.glsl');
      await sourceFile.writeAsString('');

      final out = StringBuffer();
      final err = StringBuffer();
      final result = await runShaderConverterCli(
        [
          '--input',
          sourceFile.path,
          '--output-dir',
          '${tempDir.path}/generated_shaders',
        ],
        out: out,
        err: err,
      );

      expect(result.exitCode, 1);
      expect(result.failedCount, 1);
      expect(result.convertedCount, 0);
      expect(err.toString(), contains('[FAIL]'));
      expect(err.toString(), contains('Shader source is empty'));
    });
  });
}
