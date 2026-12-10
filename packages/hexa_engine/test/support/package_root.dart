import 'dart:io';
import 'dart:isolate';

/// The folder of the package under test, wherever the tests are started from.
Future<Directory> packageRoot() async {
  final entry = await Isolate.resolvePackageUri(
    Uri.parse('package:hexa_engine/hexa_engine.dart'),
  );
  if (entry == null) {
    throw StateError('package:hexa_engine cannot be resolved');
  }
  return File.fromUri(entry).parent.parent;
}

/// Every `.dart` file under `lib/` of [root].
List<File> libSources(Directory root) => [
  for (final entity in Directory('${root.path}/lib').listSync(recursive: true))
    if (entity is File && entity.path.endsWith('.dart')) entity,
];
