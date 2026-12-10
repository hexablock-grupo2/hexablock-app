import 'dart:convert';

import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/expect_unreadable.dart';

void main() {
  const fit = GameId('hexa-fit');
  const level1 = LevelId('fit-01');
  const level2 = LevelId('fit-02');

  JsonMap throughJson(JsonMap json) => jsonDecode(jsonEncode(json)) as JsonMap;

  group('ProgressDto', () {
    test('should_rebuild_equal_dto_when_round_tripped_through_json', () {
      // Arrange
      final progress = PlayerProgress.empty(fit)
          .withBestScore(const Score(500))
          .withLevel(
            level1,
            const LevelProgress(
              completed: true,
              best: Optional.of(Score(1700)),
              stars: 3,
            ),
          )
          .withLevel(
            level2,
            const LevelProgress(
              completed: false,
              best: Optional.empty(),
              stars: 0,
            ),
          );
      final dto = ProgressDto.fromPlayerProgress(progress);

      // Act
      final read = valueOf(ProgressDto.fromJson(throughJson(dto.toJson())));
      final rebuilt = read.toPlayerProgress();

      // Assert
      expect(rebuilt.gameId, fit);
      expect(rebuilt.bestScore, const Optional.of(Score(500)));
      expect(rebuilt.levels(), progress.levels());
      expect(jsonEncode(read.toJson()), jsonEncode(dto.toJson()));
    });

    test('should_leave_out_the_best_score_when_none_was_recorded', () {
      // Arrange
      final dto = ProgressDto.fromPlayerProgress(PlayerProgress.empty(fit));

      // Act
      final json = dto.toJson();

      // Assert
      expect(json.containsKey('bestScore'), isFalse);
      expect(json['levels'], isEmpty);
    });

    test('should_accept_null_scores_when_the_server_sends_them', () {
      // Arrange
      final json = <String, dynamic>{
        'gameId': 'hexa-fit',
        'bestScore': null,
        'levels': [
          {'levelId': 'fit-01', 'completed': false, 'best': null, 'stars': 0},
        ],
      };

      // Act
      final result = ProgressDto.fromJson(json);

      // Assert
      final dto = valueOf(result);
      expect(dto.bestScore.isPresent, isFalse);
      expect(dto.levels.single.best.isPresent, isFalse);
    });

    test('should_fail_with_unreadable_data_when_game_id_is_missing', () {
      // Arrange
      final json = <String, dynamic>{'levels': <dynamic>[]};

      // Act
      final result = ProgressDto.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_levels_is_not_a_list', () {
      // Arrange
      final json = <String, dynamic>{'gameId': 'hexa-fit', 'levels': 'none'};

      // Act
      final result = ProgressDto.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test(
      'should_fail_with_unreadable_data_when_best_score_is_not_a_number',
      () {
        // Arrange
        final json = <String, dynamic>{
          'gameId': 'hexa-fit',
          'bestScore': 'lots',
          'levels': <dynamic>[],
        };

        // Act
        final result = ProgressDto.fromJson(json);

        // Assert
        expectUnreadable(result);
      },
    );

    test('should_fail_with_unreadable_data_when_one_level_entry_is_broken', () {
      // Arrange
      final json = <String, dynamic>{
        'gameId': 'hexa-fit',
        'levels': [
          {'levelId': 'fit-01', 'completed': true, 'stars': 2},
          {'levelId': 'fit-02', 'completed': true},
        ],
      };

      // Act
      final result = ProgressDto.fromJson(json);

      // Assert
      expectUnreadable(result);
    });
  });

  group('LevelProgressDto', () {
    test('should_read_the_entry_when_all_fields_are_present', () {
      // Arrange
      final json = <String, dynamic>{
        'levelId': 'fit-01',
        'completed': true,
        'best': 1500,
        'stars': 2,
      };

      // Act
      final read = LevelProgressDto.read(json);

      // Assert
      final dto = switch (read) {
        Present(:final value) => value,
        Empty() => throw StateError('Expected an entry.'),
      };
      expect(dto.levelId, 'fit-01');
      expect(dto.completed, isTrue);
      expect(dto.best, const Optional.of(1500));
      expect(dto.toLevelProgress().best, const Optional.of(Score(1500)));
      expect(dto.toLevelProgress().stars, 2);
    });

    test('should_leave_out_best_when_none_was_recorded', () {
      // Arrange
      const dto = LevelProgressDto(
        levelId: 'fit-01',
        completed: false,
        best: Optional.empty(),
        stars: 0,
      );

      // Act
      final json = dto.toJson();

      // Assert
      expect(json.containsKey('best'), isFalse);
      expect(dto.toLevelProgress().best.isPresent, isFalse);
    });

    for (final broken in <Object?>[
      'text',
      42,
      null,
      <dynamic>[],
      {'levelId': 1, 'completed': true, 'stars': 1},
      {'levelId': 'a', 'completed': 'yes', 'stars': 1},
      {'levelId': 'a', 'completed': true, 'stars': 'one'},
      {'levelId': 'a', 'completed': true, 'stars': 1, 'best': 'high'},
    ]) {
      test('should_answer_empty_when_entry_is_not_valid_$broken', () {
        // Arrange

        // Act
        final read = LevelProgressDto.read(broken);

        // Assert
        expect(read.isPresent, isFalse);
      });
    }
  });

  group('SavedGameDto', () {
    const dto = SavedGameDto(
      gameId: 'hexa-fit',
      levelId: Optional.of('fit-01'),
      seed: 123456,
      score: 0,
      moves: 4,
      undos: 1,
      playedMillis: 31000,
      state: {'board': <dynamic>[]},
    );

    test('should_rebuild_equal_dto_when_round_tripped_through_json', () {
      // Arrange

      // Act
      final read = valueOf(SavedGameDto.fromJson(throughJson(dto.toJson())));

      // Assert
      expect(read.gameId, 'hexa-fit');
      expect(read.levelId, const Optional.of('fit-01'));
      expect(read.seed, 123456);
      expect(read.score, 0);
      expect(read.moves, 4);
      expect(read.undos, 1);
      expect(read.playedMillis, 31000);
      expect(read.state, {'board': <dynamic>[]});
    });

    test('should_leave_out_the_level_when_the_game_is_endless', () {
      // Arrange
      const endless = SavedGameDto(
        gameId: 'hexa-lines',
        levelId: Optional.empty(),
        seed: 7,
        score: 90,
        moves: 3,
        undos: 0,
        playedMillis: 0,
        state: {},
      );

      // Act
      final json = endless.toJson();
      final read = valueOf(SavedGameDto.fromJson(throughJson(json)));

      // Assert
      expect(json.containsKey('levelId'), isFalse);
      expect(read.levelId.isPresent, isFalse);
    });

    for (final field in [
      'gameId',
      'seed',
      'score',
      'moves',
      'undos',
      'playedMillis',
      'state',
    ]) {
      test('should_fail_with_unreadable_data_when_field_is_missing_$field', () {
        // Arrange
        final json = throughJson(dto.toJson())..remove(field);

        // Act
        final result = SavedGameDto.fromJson(json);

        // Assert
        expectUnreadable(result);
      });
    }

    test('should_fail_with_unreadable_data_when_level_is_not_text', () {
      // Arrange
      final json = throughJson(dto.toJson())..['levelId'] = 12;

      // Act
      final result = SavedGameDto.fromJson(json);

      // Assert
      expectUnreadable(result);
    });

    test('should_fail_with_unreadable_data_when_state_is_not_an_object', () {
      // Arrange
      final json = throughJson(dto.toJson())..['state'] = 'board';

      // Act
      final result = SavedGameDto.fromJson(json);

      // Assert
      expectUnreadable(result);
    });
  });
}
