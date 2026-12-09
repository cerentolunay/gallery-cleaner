import 'dart:convert';
import 'dart:io';

/// The design JSON is the sole editable source of visual token values.
Future<void> main(List<String> arguments) async {
  final source = File('docs/design/tokens/theme.json');
  final tokens =
      jsonDecode(await source.readAsString()) as Map<String, dynamic>;
  if (tokens['status'] != 'approved') {
    throw StateError('Design tokens must be approved before generation');
  }
  final output = File('lib/app/design_tokens.g.dart');
  final temporary = await Directory.systemTemp.createTemp('gallery_tokens_');
  final generated = File('${temporary.path}/design_tokens.g.dart');
  try {
    await generated.writeAsString(
      '// GENERATED from docs/design/tokens/theme.json. Do not edit.\n'
      '// Regenerate: dart run tools/generate_design_tokens.dart\n'
      'const Map<String, dynamic> designTokens = '
      '${const JsonEncoder.withIndent('  ').convert(tokens)};\n',
    );
    final format = await Process.run(Platform.resolvedExecutable, [
      'format',
      generated.path,
    ]);
    if (format.exitCode != 0) throw StateError('Token formatting failed');
    final expected = await generated.readAsString();
    if (arguments.contains('--check')) {
      if (!await output.exists() ||
          (await output.readAsString()).replaceAll('\r\n', '\n') !=
              expected.replaceAll('\r\n', '\n')) {
        stderr.writeln('Generated design tokens are stale. Run the generator.');
        exitCode = 1;
      }
    } else {
      await output.writeAsString(expected);
    }
  } finally {
    await generated.delete();
    await temporary.delete();
  }
}
