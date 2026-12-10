import 'dart:io';
import 'dart:isolate';

import 'package:test/test.dart';

/// The `lib/` folder of this package, found through the package itself so it
/// does not depend on where the tests are run from.
Future<Directory> libDirectory() async {
  final barrel = await Isolate.resolvePackageUri(
    Uri.parse('package:hexa_variants/hexa_variants.dart'),
  );
  if (barrel == null) {
    fail('The package hexa_variants cannot be found');
  }
  return File.fromUri(barrel).parent;
}

/// Every `.dart` file under [directory], found by walking its folders.
List<File> dartFilesUnder(Directory directory) => [
  for (final entity in directory.listSync(recursive: true))
    if (entity is File && entity.path.endsWith('.dart')) entity,
];

final RegExp _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

/// The paths in the `import` and `export` lines of [file].
List<String> directivesOf(File file) => [
  for (final match in _directive.allMatches(file.readAsStringSync()))
    match.group(1)!,
];
