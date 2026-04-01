import 'dart:io';

import 'package:args/args.dart';
import 'package:romantic_shader_widget/utils/shader_converter.dart';

/// Summary result for one CLI run.
class ShaderConverterCliResult {
  /// Process exit code (0 on success).
  final int exitCode;

  /// Number of shader files converted.
  final int convertedCount;

  /// Number of files skipped (typically due to existing outputs).
  final int skippedCount;

  /// Number of files that failed conversion.
  final int failedCount;

  const ShaderConverterCliResult({
    required this.exitCode,
    required this.convertedCount,
    required this.skippedCount,
    required this.failedCount,
  });
}

/// Runs the shader conversion CLI with [args].
///
/// Returns a structured summary and does not call `exit()` directly.
Future<ShaderConverterCliResult> runShaderConverterCli(
  List<String> args, {
  StringSink? out,
  StringSink? err,
}) async {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;

  _ParsedArgs parsed;
  try {
    parsed = _parseArgs(args);
  } on FormatException catch (error) {
    stderrSink.writeln(error.message);
    _printUsage(stdoutSink);
    return const ShaderConverterCliResult(
      exitCode: 64,
      convertedCount: 0,
      skippedCount: 0,
      failedCount: 0,
    );
  }

  if (parsed.showHelp) {
    _printUsage(stdoutSink);
    return const ShaderConverterCliResult(
      exitCode: 0,
      convertedCount: 0,
      skippedCount: 0,
      failedCount: 0,
    );
  }

  final inputEntity = FileSystemEntity.typeSync(parsed.inputPath);
  if (inputEntity == FileSystemEntityType.notFound) {
    stderrSink.writeln('Input path not found: ${parsed.inputPath}');
    return const ShaderConverterCliResult(
      exitCode: 2,
      convertedCount: 0,
      skippedCount: 0,
      failedCount: 0,
    );
  }

  final outputDir = Directory(parsed.outputDirPath);
  if (!parsed.dryRun) {
    outputDir.createSync(recursive: true);
  }

  Directory? propertiesDir;
  if (parsed.propertiesDirPath != null) {
    propertiesDir = Directory(parsed.propertiesDirPath!);
    if (!parsed.dryRun) {
      propertiesDir.createSync(recursive: true);
    }
  }

  final sourceFiles = _collectSourceFiles(parsed.inputPath, inputEntity);
  if (sourceFiles.isEmpty) {
    stderrSink.writeln('No .glsl files found from input: ${parsed.inputPath}');
    return const ShaderConverterCliResult(
      exitCode: 2,
      convertedCount: 0,
      skippedCount: 0,
      failedCount: 0,
    );
  }

  final converter = ShaderConverter();
  var convertedCount = 0;
  var failedCount = 0;
  var skippedCount = 0;

  for (final sourceFile in sourceFiles) {
    final sourceBaseName = _basenameWithoutExtension(sourceFile.path);
    final outputBaseName = parsed.fileNameMap[sourceBaseName] ?? sourceBaseName;
    final targetShaderPath = '${outputDir.path}/$outputBaseName.frag';
    final targetShaderFile = File(targetShaderPath);

    ShaderConversionOutput result;
    try {
      final source = sourceFile.readAsStringSync();
      result = converter.convert(source);
    } on IOException catch (error) {
      failedCount++;
      stderrSink.writeln('[FAIL] ${sourceFile.path} -> $targetShaderPath');
      stderrSink.writeln('  - [error] $error');
      continue;
    }

    if (result.hasErrors) {
      failedCount++;
      stderrSink.writeln('[FAIL] ${sourceFile.path} -> $targetShaderPath');
      for (final issue in result.issues) {
        final level = issue.isError ? 'error' : 'warn';
        stderrSink.writeln('  - [$level] ${issue.message}');
      }
      continue;
    }

    if (!parsed.overwrite && targetShaderFile.existsSync()) {
      skippedCount++;
      stdoutSink.writeln(
          '[SKIP] $targetShaderPath already exists (use --overwrite).');
      continue;
    }

    if (!parsed.dryRun) {
      final shaderOutput = parsed.mobileCompatible
          ? _makeMobileCompatibleShader(result.shaderSource)
          : result.shaderSource;
      targetShaderFile.writeAsStringSync(shaderOutput);
      if (propertiesDir != null) {
        final propertiesPath = '${propertiesDir.path}/$outputBaseName.json';
        final propertiesFile = File(propertiesPath);
        propertiesFile.writeAsStringSync(result.propertiesJson());
      }
    }

    convertedCount++;
    stdoutSink.writeln('[OK] ${sourceFile.path} -> $targetShaderPath');
    for (final issue in result.issues) {
      stdoutSink.writeln('  - [warn] ${issue.message}');
    }
  }

  stdoutSink.writeln('');
  stdoutSink.writeln('Conversion summary:');
  stdoutSink.writeln('  Converted: $convertedCount');
  stdoutSink.writeln('  Skipped:   $skippedCount');
  stdoutSink.writeln('  Failed:    $failedCount');

  return ShaderConverterCliResult(
    exitCode: failedCount > 0 ? 1 : 0,
    convertedCount: convertedCount,
    skippedCount: skippedCount,
    failedCount: failedCount,
  );
}

class _ParsedArgs {
  final String inputPath;
  final String outputDirPath;
  final String? propertiesDirPath;
  final bool overwrite;
  final bool dryRun;
  final bool mobileCompatible;
  final bool showHelp;
  final Map<String, String> fileNameMap;

  const _ParsedArgs({
    required this.inputPath,
    required this.outputDirPath,
    required this.propertiesDirPath,
    required this.overwrite,
    required this.dryRun,
    required this.mobileCompatible,
    required this.showHelp,
    required this.fileNameMap,
  });
}

_ParsedArgs _parseArgs(List<String> args) {
  final parser = ArgParser(allowTrailingOptions: false)
    ..addOption('input',
        help: 'Source .glsl file or directory.', valueHelp: 'path')
    ..addOption('output-dir',
        help: 'Destination directory for .frag files.', valueHelp: 'path')
    ..addOption('properties-dir',
        help: 'Destination directory for generated .json properties.',
        valueHelp: 'path')
    ..addMultiOption('map',
        help:
            'Basename mapping override(s). Use source:target or comma-separated entries.',
        valueHelp: 'a:b,c:d')
    ..addFlag('overwrite',
        help: 'Overwrite existing output files.', negatable: false)
    ..addFlag('dry-run',
        help: 'Validate and report without writing files.', negatable: false)
    ..addFlag('mobile-compat',
        help: 'Emit mobile precision fallback for highp declaration.',
        defaultsTo: true)
    ..addFlag('help', abbr: 'h', help: 'Show help.', negatable: false);

  ArgResults results;
  try {
    results = parser.parse(args);
  } on ArgParserException catch (error) {
    throw FormatException('Argument error: ${error.message}');
  }

  final showHelp = results['help'] as bool;
  final inputPath = results['input'] as String?;
  final outputDirPath = results['output-dir'] as String?;

  if (!showHelp && (inputPath == null || outputDirPath == null)) {
    throw const FormatException(
      'Missing required arguments: --input and --output-dir are required.',
    );
  }

  final fileNameMap = _parseFileNameMap(results['map'] as List<String>);

  return _ParsedArgs(
    inputPath: inputPath ?? '',
    outputDirPath: outputDirPath ?? '',
    propertiesDirPath: results['properties-dir'] as String?,
    overwrite: results['overwrite'] as bool,
    dryRun: results['dry-run'] as bool,
    mobileCompatible: results['mobile-compat'] as bool,
    showHelp: showHelp,
    fileNameMap: fileNameMap,
  );
}

Map<String, String> _parseFileNameMap(List<String> rawValues) {
  final map = <String, String>{};
  for (final raw in rawValues) {
    if (raw.trim().isEmpty) {
      continue;
    }
    final pairs = raw.split(',');
    for (final pair in pairs) {
      final trimmed = pair.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final separator = trimmed.indexOf(':');
      if (separator <= 0 || separator == trimmed.length - 1) {
        throw FormatException(
          'Invalid --map entry "$trimmed". Expected format: source:target.',
        );
      }

      final key = trimmed.substring(0, separator).trim();
      final value = trimmed.substring(separator + 1).trim();
      if (key.isEmpty || value.isEmpty) {
        throw FormatException(
          'Invalid --map entry "$trimmed". Expected non-empty source and target.',
        );
      }
      map[key] = value;
    }
  }
  return map;
}

List<File> _collectSourceFiles(
  String inputPath,
  FileSystemEntityType inputType,
) {
  if (inputType == FileSystemEntityType.file) {
    final file = File(inputPath);
    if (!file.path.toLowerCase().endsWith('.glsl')) {
      return const [];
    }
    return [file];
  }

  final dir = Directory(inputPath);
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.toLowerCase().endsWith('.glsl'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

String _basenameWithoutExtension(String path) {
  final normalized = path.replaceAll('\\', '/');
  final baseName = normalized.split('/').last;
  final dotIndex = baseName.lastIndexOf('.');
  if (dotIndex <= 0) {
    return baseName;
  }
  return baseName.substring(0, dotIndex);
}

String _makeMobileCompatibleShader(String shaderSource) {
  if (shaderSource.contains('GL_FRAGMENT_PRECISION_HIGH')) {
    return shaderSource;
  }

  final precisionPattern =
      RegExp(r'^\s*precision\s+highp\s+float\s*;\s*$', multiLine: true);
  if (!precisionPattern.hasMatch(shaderSource)) {
    return shaderSource;
  }

  return shaderSource.replaceFirst(
    precisionPattern,
    '''#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif''',
  );
}

void _printUsage(StringSink out) {
  out.writeln('Universal GLSL -> Flutter shader converter');
  out.writeln('');
  out.writeln('Usage:');
  out.writeln(
      '  shader_converter --input <file-or-dir> --output-dir <dir> [options]');
  out.writeln('');
  out.writeln('Options:');
  out.writeln(
      '  --input <path>             Source .glsl file or directory (required).');
  out.writeln(
      '  --output-dir <path>        Destination directory for .frag files (required).');
  out.writeln(
      '  --properties-dir <path>    Destination directory for generated .json properties.');
  out.writeln(
      '  --map <a:b,c:d>            Optional basename mapping overrides (repeatable).');
  out.writeln('  --overwrite                Overwrite existing output files.');
  out.writeln(
      '  --dry-run                  Validate and report without writing files.');
  out.writeln(
      '  --no-mobile-compat         Keep original highp precision line as-is.');
  out.writeln('  --help, -h                 Show help.');
}
