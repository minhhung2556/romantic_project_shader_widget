import 'dart:io';

import 'package:romantic_shader_widget/cli/shader_converter_cli.dart';

Future<void> main(List<String> args) async {
  final result = await runShaderConverterCli(args);
  exitCode = result.exitCode;
}
