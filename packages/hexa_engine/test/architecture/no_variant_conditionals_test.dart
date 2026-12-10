import 'dart:io';

import 'package:test/test.dart';

import '../support/package_root.dart';

/// The code of [file], without line comments (doc comments may give a
/// variant as an example).
String codeOf(File file) => file
    .readAsLinesSync()
    .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
    .join('\n');

void main() {
  late Directory root;

  setUpAll(() async => root = await packageRoot());

  group('engine independence from the variants', () {
    test('should_never_name_a_variant_when_scanning_engine_sources', () {
      // Arrange
      final variantNames = RegExp(
        r'hexa-(lines|fit|sort|merge)|'
        r'\b(Lines|Fit|Sort|Merge)(Rules|Factory|State|Move|Scoring)\b|'
        r'\bHexa(Lines|Fit|Sort|Merge)',
      );
      final offenders = <String>[];

      // Act
      for (final file in libSources(root)) {
        if (variantNames.hasMatch(codeOf(file))) {
          offenders.add(file.path);
        }
      }

      // Assert
      expect(offenders, isEmpty);
    });

    test('should_never_check_the_game_id_when_scanning_engine_sources', () {
      // Arrange
      final gameIdChecks = RegExp(
        r'gameId\(\)\s*(==|!=)|\.value\s*(==|!=)\s*[\x27"]|case\s+GameId\(',
      );
      final offenders = <String>[];

      // Act
      for (final file in libSources(root)) {
        if (gameIdChecks.hasMatch(codeOf(file))) {
          offenders.add(file.path);
        }
      }

      // Assert
      expect(offenders, isEmpty);
    });
  });
}
