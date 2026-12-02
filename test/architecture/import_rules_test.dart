import 'package:flutter_test/flutter_test.dart';

import 'import_rules.dart';

void main() {
  const adapterPath = 'lib/adapters/presentation/home_view_model.dart';

  test('should_report_violation_when_adapter_imports_flutter_foundation', () {
    // Arrange
    const source = "import 'package:flutter/foundation.dart';\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations.map((v) => v.uri), ['package:flutter/foundation.dart']);
    expect(violations.single.line, 1);
  });

  test('should_report_violation_when_adapter_imports_a_plugin_package', () {
    // Arrange
    const source =
        "import 'dart:async';\n"
        "import 'package:shared_preferences/shared_preferences.dart';\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations.map((v) => v.uri), [
      'package:shared_preferences/shared_preferences.dart',
    ]);
    expect(violations.single.line, 2);
  });

  test('should_report_violation_when_adapter_imports_dart_ui', () {
    // Arrange
    const source = "import 'dart:ui';\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations.map((v) => v.uri), ['dart:ui']);
  });

  test(
    'should_report_violation_when_relative_import_points_into_frameworks',
    () {
      // Arrange
      const source = "import '../../frameworks/theme/hexa_theme.dart';\n";

      // Act
      final violations = findLayerViolations(
        filePath: adapterPath,
        source: source,
      );

      // Assert
      expect(violations.map((v) => v.uri), [
        '../../frameworks/theme/hexa_theme.dart',
      ]);
    },
  );

  test('should_report_no_violation_when_adapter_imports_dart_async', () {
    // Arrange
    const source = "import 'dart:async';\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations, isEmpty);
  });

  test('should_report_no_violation_when_import_stays_inside_adapters', () {
    // Arrange
    const source =
        "import 'observable_view_model.dart';\n"
        "import '../mappers/cell_view_mapper.dart';\n"
        "import 'package:hexablock_app/adapters/presentation/cell_view.dart';\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations, isEmpty);
  });

  test('should_report_violation_when_adapter_exports_a_forbidden_library', () {
    // Arrange
    const source = "export 'package:flutter/widgets.dart' show Widget;\n";

    // Act
    final violations = findLayerViolations(
      filePath: adapterPath,
      source: source,
    );

    // Assert
    expect(violations.map((v) => v.uri), ['package:flutter/widgets.dart']);
  });

  test('should_allow_shared_preferences_when_file_is_a_repository', () {
    // Arrange
    const source =
        "import 'package:shared_preferences/shared_preferences.dart';\n";

    // Act
    final violations = findLayerViolations(
      filePath: 'lib/adapters/repositories/prefs_settings_repo.dart',
      source: source,
    );

    // Assert
    expect(violations, isEmpty);
  });

  test('should_report_violation_when_repository_imports_flutter', () {
    // Arrange
    const source = "import 'package:flutter/foundation.dart';\n";

    // Act
    final violations = findLayerViolations(
      filePath: 'lib/adapters/repositories/prefs_settings_repo.dart',
      source: source,
    );

    // Assert
    expect(violations.map((v) => v.uri), ['package:flutter/foundation.dart']);
  });

  test(
    'should_report_violation_when_view_model_imports_shared_preferences',
    () {
      // Arrange
      const source =
          "import 'package:shared_preferences/shared_preferences.dart';\n";

      // Act
      final violations = findLayerViolations(
        filePath: adapterPath,
        source: source,
      );

      // Assert
      expect(violations.map((v) => v.uri), [
        'package:shared_preferences/shared_preferences.dart',
      ]);
    },
  );
}
