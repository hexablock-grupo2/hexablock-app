@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

import '../support/lib_sources.dart';

/// The folder name of [entity]: its last path segment.
String nameOf(FileSystemEntity entity) =>
    entity.uri.pathSegments.where((segment) => segment.isNotEmpty).last;

void main() {
  late Directory lib;
  late Directory src;
  late List<Directory> variantFolders;

  setUpAll(() async {
    lib = await libDirectory();
    src = Directory('${lib.path}/src');
    variantFolders = [
      for (final entity in src.listSync())
        if (entity is Directory && nameOf(entity) != 'shared') entity,
    ];
  });

  group('variant folders', () {
    test('should_have_one_folder_per_variant_when_scanning_lib', () {
      // Arrange
      const expected = {'hexa_fit', 'hexa_lines', 'hexa_merge', 'hexa_sort'};

      // Act
      final names = variantFolders.map(nameOf).toSet();

      // Assert
      expect(names, expected);
    });

    test(
      'should_not_import_another_variant_folder_when_scanning_a_variant',
      () {
        // Arrange
        final names = variantFolders.map(nameOf).toList();

        // Act
        final violations = [
          for (final folder in variantFolders)
            for (final file in dartFilesUnder(folder))
              for (final path in directivesOf(file))
                for (final other in names.where(
                  (name) => name != nameOf(folder),
                ))
                  if (path.contains('$other/')) '${file.path} uses $path',
        ];

        // Assert
        expect(violations, isEmpty);
      },
    );

    test('should_not_import_any_variant_folder_when_scanning_shared', () {
      // Arrange
      final shared = Directory('${src.path}/shared');
      final names = variantFolders.map(nameOf).toList();

      // Act
      final violations = [
        for (final file in dartFilesUnder(shared))
          for (final path in directivesOf(file))
            if (names.any((name) => path.contains('$name/')))
              '${file.path} uses $path',
      ];

      // Assert
      expect(violations, isEmpty);
    });
  });

  group('contract suite', () {
    test(
      'should_run_the_contract_suite_on_every_variant_when_a_folder_exists',
      () {
        // Arrange: the game id each factory declares, found by scanning lib
        final declared = RegExp(r'''GameId\('([^']+)'\)''');
        final factoryIds = {
          for (final folder in variantFolders)
            for (final file in dartFilesUnder(folder))
              if (file.path.endsWith('_factory.dart'))
                ...declared
                    .allMatches(file.readAsStringSync())
                    .map((match) => match.group(1)!),
        };
        final contract = File(
          '${lib.parent.path}/test/shared/variant_factory_contract_test.dart',
        ).readAsStringSync();

        // Act
        final untested = [
          for (final id in factoryIds)
            if (!contract.contains("GameId('$id')")) id,
        ];

        // Assert
        expect(factoryIds, hasLength(variantFolders.length));
        expect(untested, isEmpty);
      },
    );
  });

  group('dependency rule', () {
    test('should_import_only_hexa_common_hexa_engine_meta_and_dart_core_when_scanning_lib', () {
      // Arrange
      const allowedPackages = [
        'package:hexa_common/',
        'package:hexa_engine/',
        'package:meta/',
      ];

      // Act: a path with a scheme is a package or a library of the SDK
      final violations = [
        for (final file in dartFilesUnder(lib))
          for (final path in directivesOf(file))
            if (path.contains(':') &&
                !path.startsWith('dart:') &&
                !allowedPackages.any(path.startsWith))
              '${file.path} imports $path',
      ];

      // Assert
      expect(violations, isEmpty);
    });

    test('should_use_relative_imports_when_a_file_needs_its_own_package', () {
      // Arrange
      const ownPackage = 'package:hexa_variants/';

      // Act
      final violations = [
        for (final file in dartFilesUnder(src))
          for (final path in directivesOf(file))
            if (path.startsWith(ownPackage)) '${file.path} imports $path',
      ];

      // Assert
      expect(violations, isEmpty);
    });
  });

  group('barrel', () {
    test(
      'should_export_every_source_file_when_the_package_is_used_from_outside',
      () {
        // Arrange
        final barrel = File('${lib.path}/hexa_variants.dart');
        final exported = directivesOf(barrel).toSet();

        // Act
        final missing = [
          for (final file in dartFilesUnder(src))
            if (!exported.contains('src/${file.path.split('/src/').last}'))
              file.path,
        ];

        // Assert
        expect(missing, isEmpty);
      },
    );
  });
}
