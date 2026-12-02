// Dependency rule for the interface adapters layer (ADR-0002, ADR-0004).
// Allowlist: a file under lib/adapters may only depend on pure Dart libraries
// and on its own layer. Only the repositories (lib/adapters/repositories/)
// may also use the libraries the v0 class diagram gives them ("Repositorios
// (usan las librerías directamente)"). Text-based check of import/export
// lines, not a full parse.

/// One import or export in [filePath] that the adapters layer may not use.
class ImportViolation {
  const ImportViolation({
    required this.filePath,
    required this.line,
    required this.uri,
  });

  final String filePath;
  final int line;
  final String uri;

  @override
  String toString() => '$filePath:$line depends on "$uri"';
}

/// Pure Dart core libraries. `dart:ui` and `dart:io` are framework and
/// infrastructure concerns, so they are left out on purpose.
const Set<String> allowedDartLibraries = {
  'dart:async',
  'dart:collection',
  'dart:convert',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

/// Packages the adapters layer may import. Add the engine packages
/// (`package:hexa_engine/`, `package:hexa_application/`) when they exist.
const List<String> allowedPackagePrefixes = ['package:hexablock_app/adapters/'];

/// Libraries the v0 diagram lets layer 3 repositories use directly
/// (`PrefsProgressRepo`, `PrefsSettingsRepo` and `PrefsSessionRepo` hold
/// `SharedPreferences`). Nothing else in layer 3 may import them.
const List<String> repositoryPackagePrefixes = ['package:shared_preferences/'];

const String _adaptersRoot = 'lib/adapters/';
const String _repositoriesRoot = 'lib/adapters/repositories/';

final RegExp _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
);

/// Returns every import or export in [source] that breaks the rule.
///
/// [filePath] is the repository-relative path of the file with forward
/// slashes (for example `lib/adapters/presentation/home_view_model.dart`);
/// it is used to resolve relative imports.
List<ImportViolation> findLayerViolations({
  required String filePath,
  required String source,
}) {
  final violations = <ImportViolation>[];
  final lines = source.split('\n');
  for (var index = 0; index < lines.length; index++) {
    final match = _directive.firstMatch(lines[index]);
    if (match == null) continue;
    final uri = match.group(1)!;
    if (!_isAllowed(uri, filePath)) {
      violations.add(
        ImportViolation(filePath: filePath, line: index + 1, uri: uri),
      );
    }
  }
  return violations;
}

bool _isAllowed(String uri, String filePath) {
  if (uri.startsWith('dart:')) return allowedDartLibraries.contains(uri);
  if (uri.startsWith('package:')) {
    if (allowedPackagePrefixes.any(uri.startsWith)) return true;
    return filePath.startsWith(_repositoriesRoot) &&
        repositoryPackagePrefixes.any(uri.startsWith);
  }
  if (Uri.parse(uri).hasScheme) return false;
  final resolved = Uri.parse(filePath).resolve(uri).path;
  return resolved.startsWith(_adaptersRoot);
}
