import 'dart:async';
import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../support/api_rig.dart';
import '../support/expect_unreadable.dart';
import '../support/in_memory_key_value_store.dart';
import '../support/level_fixtures.dart';
import '../support/stub_level_source.dart';

const _fit = GameId('hexa-fit');

List<JsonMap> _levelsJson(List<LevelDto> levels) => [
  for (final level in levels) level.toJson(),
];

List<String> _idsOf(Result<List<LevelDto>, AppError> result) => [
  for (final level in valueOf(result)) level.id,
];

void main() {
  late InMemoryKeyValueStore device;

  /// The rig of the source made by the last call to `primed`.
  late ApiRig primedRig;
  final twoLevels = [
    levelDto('hexa-fit-01'),
    levelDto('hexa-fit-02', order: 2),
  ];

  setUp(() {
    device = InMemoryKeyValueStore();
  });

  CachedRemoteLevelSource sourceOf(
    ApiRig rig, {
    Duration timeout = CachedRemoteLevelSource.defaultTimeout,
  }) => CachedRemoteLevelSource(api: rig.api, cache: device, timeout: timeout);

  /// A source whose cache already holds [levels] under the ETag `"v1"`.
  Future<CachedRemoteLevelSource> primed(
    List<LevelDto> levels,
    Future<http.Response> Function(http.Request request) next,
  ) async {
    var first = true;
    final rig = ApiRig((request) {
      if (first) {
        first = false;
        return Future.value(
          jsonResponse(200, _levelsJson(levels), headers: {'etag': '"v1"'}),
        );
      }
      return next(request);
    });
    final source = sourceOf(rig);
    await mustSucceed(source.refresh(_fit));
    primedRig = rig;
    return source;
  }

  group('CachedRemoteLevelSource refresh', () {
    test(
      'should_save_the_levels_and_the_etag_when_server_answers_200',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => jsonResponse(
            200,
            _levelsJson(twoLevels),
            headers: {'etag': '"v1"'},
          ),
        );
        final source = sourceOf(rig);

        // Act
        final refreshed = await source.refresh(_fit);
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(refreshed.isSuccess, isTrue);
        expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
        expect(device.texts['levels-etag.hexa-fit'], '"v1"');
        expect(rig.sent.single.method, 'GET');
        expect(rig.sent.single.url.path, '/games/hexa-fit/levels');
        expect(rig.sent.single.headers.containsKey('authorization'), isFalse);
        expect(rig.sent.single.headers.containsKey('if-none-match'), isFalse);
      },
    );

    test('should_keep_cached_levels_when_server_answers_304', () async {
      // Arrange
      final source = await primed(twoLevels, (_) async => emptyResponse(304));

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
      expect(primedRig.sent.last.headers['if-none-match'], '"v1"');
    });

    test('should_replace_the_levels_when_the_etag_changed', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(
          200,
          _levelsJson([levelDto('hexa-fit-03', order: 3)]),
          headers: {'etag': '"v2"'},
        ),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(_idsOf(levels), ['hexa-fit-03']);
      expect(device.texts['levels-etag.hexa-fit'], '"v2"');
    });

    test('should_forget_the_old_etag_when_the_answer_has_none', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(200, _levelsJson(twoLevels)),
      );

      // Act
      final refreshed = await source.refresh(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(device.texts.containsKey('levels-etag.hexa-fit'), isFalse);
    });

    test(
      'should_skip_a_level_when_its_schema_version_is_not_supported',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => jsonResponse(
            200,
            _levelsJson([
              levelDto('hexa-fit-01'),
              levelDto('hexa-fit-02', order: 2, schemaVersion: 2),
            ]),
          ),
        );
        final source = sourceOf(rig);

        // Act
        final refreshed = await source.refresh(_fit);
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(refreshed.isSuccess, isTrue);
        expect(_idsOf(levels), ['hexa-fit-01']);
      },
    );

    test('should_ask_again_without_etag_when_a_level_was_skipped', () async {
      // Arrange
      final source = await primed(
        [
          levelDto('hexa-fit-01'),
          levelDto('hexa-fit-02', order: 2, schemaVersion: 2),
        ],
        (_) async => jsonResponse(
          200,
          _levelsJson(twoLevels),
          headers: {'etag': '"v1"'},
        ),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(primedRig.sent.last.headers.containsKey('if-none-match'), isFalse);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test('should_forget_the_old_etag_when_a_new_level_is_skipped', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(
          200,
          _levelsJson([
            ...twoLevels,
            levelDto('hexa-fit-03', order: 3, schemaVersion: 2),
          ]),
          headers: {'etag': '"v2"'},
        ),
      );

      // Act
      final refreshed = await source.refresh(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(device.texts.containsKey('levels-etag.hexa-fit'), isFalse);
    });

    test('should_keep_cached_levels_when_the_connection_fails', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => throw const FormatException('down'),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(errorOf(refreshed), AdapterErrors.networkUnavailable);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test('should_keep_cached_levels_when_the_server_fails', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => errorResponse(500, 'internal'),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(errorOf(refreshed).code, 'internal');
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test(
      'should_keep_cached_levels_when_the_server_does_not_answer_in_time',
      () async {
        // Arrange
        final source = await primed(
          twoLevels,
          (_) => Completer<http.Response>().future,
        );
        final quick = CachedRemoteLevelSource(
          api: primedRig.api,
          cache: device,
          timeout: const Duration(milliseconds: 20),
        );

        // Act
        final refreshed = await quick.refresh(_fit);
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(errorOf(refreshed), AdapterErrors.networkUnavailable);
        expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
      },
    );

    test('should_keep_cached_levels_when_the_answer_is_not_a_list', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(200, {'levels': <Object>[]}),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(errorOf(refreshed), AdapterErrors.invalidResponse);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test('should_keep_cached_levels_when_a_level_is_malformed', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(200, [
          levelDto('hexa-fit-03', order: 3).toJson(),
          {'id': 'hexa-fit-04'},
        ]),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(errorOf(refreshed), AdapterErrors.invalidResponse);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test('should_keep_cached_levels_when_an_entry_is_not_an_object', () async {
      // Arrange
      final source = await primed(
        twoLevels,
        (_) async => jsonResponse(200, [7]),
      );

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(errorOf(refreshed), AdapterErrors.invalidResponse);
      expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
    });

    test(
      'should_keep_cached_levels_when_a_level_belongs_to_another_game',
      () async {
        // Arrange
        final source = await primed(
          twoLevels,
          (_) async => jsonResponse(200, [
            levelDto('hexa-sort-01', gameId: 'hexa-sort').toJson(),
          ]),
        );

        // Act
        final refreshed = await source.refresh(_fit);
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(errorOf(refreshed), AdapterErrors.invalidResponse);
        expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
      },
    );

    test('should_answer_success_when_304_comes_with_nothing_saved', () async {
      // Arrange
      final rig = ApiRig((_) async => emptyResponse(304));
      final source = sourceOf(rig);

      // Act
      final refreshed = await source.refresh(_fit);
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(refreshed.isSuccess, isTrue);
      expect(valueOf(levels), isEmpty);
    });

    test(
      'should_not_send_the_etag_when_the_saved_levels_are_damaged',
      () async {
        // Arrange
        final source = await primed(
          twoLevels,
          (_) async => jsonResponse(200, _levelsJson(twoLevels)),
        );
        device.texts['levels.hexa-fit'] = '{not json';

        // Act
        final refreshed = await source.refresh(_fit);
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(refreshed.isSuccess, isTrue);
        expect(
          primedRig.sent.last.headers.containsKey('if-none-match'),
          isFalse,
        );
        expect(_idsOf(levels), ['hexa-fit-01', 'hexa-fit-02']);
      },
    );

    test('should_fail_when_the_levels_cannot_be_saved', () async {
      // Arrange
      final rig = ApiRig(
        (_) async => jsonResponse(200, _levelsJson(twoLevels)),
      );
      final source = sourceOf(rig);
      device.failWrites = true;

      // Act
      final refreshed = await source.refresh(_fit);

      // Assert
      expect(errorOf(refreshed), const AppError.storageUnavailable());
    });

    test(
      'should_fail_without_asking_the_server_when_the_device_cannot_read',
      () async {
        // Arrange
        final rig = ApiRig(
          (_) async => jsonResponse(200, _levelsJson(twoLevels)),
        );
        final source = sourceOf(rig);
        device.failReads = true;

        // Act
        final refreshed = await source.refresh(_fit);

        // Assert
        expectUnreadable(refreshed);
        expect(rig.sent, isEmpty);
      },
    );
  });

  group('CachedRemoteLevelSource levelsOf', () {
    test('should_answer_no_levels_when_nothing_was_saved', () async {
      // Arrange
      final source = sourceOf(ApiRig((_) async => emptyResponse(304)));

      // Act
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(valueOf(levels), isEmpty);
    });

    test('should_answer_no_levels_when_the_saved_text_is_damaged', () async {
      // Arrange
      final source = sourceOf(ApiRig((_) async => emptyResponse(304)));
      device.texts['levels.hexa-fit'] = '[{"id": 1}]';

      // Act
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(valueOf(levels), isEmpty);
    });

    test(
      'should_answer_no_levels_when_the_saved_list_has_a_non_object',
      () async {
        // Arrange
        final source = sourceOf(ApiRig((_) async => emptyResponse(304)));
        device.texts['levels.hexa-fit'] = '[1]';

        // Act
        final levels = await source.levelsOf(_fit);

        // Assert
        expect(valueOf(levels), isEmpty);
      },
    );

    test('should_answer_no_levels_when_the_saved_text_is_not_a_list', () async {
      // Arrange
      final source = sourceOf(ApiRig((_) async => emptyResponse(304)));
      device.texts['levels.hexa-fit'] = jsonEncode({'a': 1});

      // Act
      final levels = await source.levelsOf(_fit);

      // Assert
      expect(valueOf(levels), isEmpty);
    });

    test(
      'should_keep_the_levels_of_each_game_apart_when_two_are_saved',
      () async {
        // Arrange
        final rig = ApiRig(
          (request) async => request.url.path == '/games/hexa-sort/levels'
              ? jsonResponse(200, [
                  levelDto(
                    'hexa-sort-01',
                    gameId: 'hexa-sort',
                    section: sortSection(),
                  ).toJson(),
                ])
              : jsonResponse(200, _levelsJson(twoLevels)),
        );
        final source = sourceOf(rig);
        await mustSucceed(source.refresh(_fit));
        await mustSucceed(source.refresh(const GameId('hexa-sort')));

        // Act
        final fit = await source.levelsOf(_fit);
        final sort = await source.levelsOf(const GameId('hexa-sort'));

        // Assert
        expect(_idsOf(fit), ['hexa-fit-01', 'hexa-fit-02']);
        expect(_idsOf(sort), ['hexa-sort-01']);
      },
    );

    test('should_fail_when_the_device_cannot_read', () async {
      // Arrange
      final source = sourceOf(ApiRig((_) async => emptyResponse(304)));
      device.failReads = true;

      // Act
      final levels = await source.levelsOf(_fit);

      // Assert
      expectUnreadable(levels);
    });
  });

  group('CachedRemoteLevelSource with the bundled levels', () {
    test(
      'should_show_the_bundled_levels_when_offline_with_nothing_cached',
      () async {
        // Arrange
        final rig = ApiRig((_) async => throw const FormatException('down'));
        final composite = CompositeLevelSource([
          StubLevelSource([levelDto('hexa-fit-01')]),
          sourceOf(rig),
        ]);

        // Act
        final refreshed = await composite.refresh(_fit);
        final levels = await composite.levelsOf(_fit);

        // Assert
        expect(errorOf(refreshed), AdapterErrors.networkUnavailable);
        expect(_idsOf(levels), ['hexa-fit-01']);
      },
    );

    test('should_prefer_the_server_level_when_it_has_the_same_id', () async {
      // Arrange
      final rig = ApiRig(
        (_) async =>
            jsonResponse(200, [levelDto('hexa-fit-01', order: 5).toJson()]),
      );
      final composite = CompositeLevelSource([
        StubLevelSource([levelDto('hexa-fit-01')]),
        sourceOf(rig),
      ]);
      await mustSucceed(composite.refresh(_fit));

      // Act
      final levels = valueOf(await composite.levelsOf(_fit));

      // Assert
      expect(levels.single.order, 5);
    });
  });
}
