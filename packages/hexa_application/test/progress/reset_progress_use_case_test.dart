import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../support/fake_game_ports.dart';
import '../support/result_reading.dart';

void main() {
  const lines = GameId('hexa-lines');
  const fit = GameId('hexa-fit');

  late InMemoryProgressRepository progress;
  late ResetProgressUseCase useCase;

  setUp(() {
    progress = InMemoryProgressRepository();
    progress.saved[lines] = PlayerProgress.empty(lines)
        .withBestScore(const Score(420));
    progress.saved[fit] = PlayerProgress.empty(fit)
        .withBestScore(const Score(90));
    useCase = ResetProgressUseCase(progress);
  });

  group('ResetProgressUseCase', () {
    test('should_answer_empty_progress_when_reset', () async {
      // Arrange

      // Act
      final result = await useCase.execute(const ResetProgress(lines));

      // Assert
      expect(result.isSuccess, isTrue);
      final loaded = valueOf(await progress.load(lines));
      expect(loaded.bestScore.isPresent, isFalse);
    });

    test('should_keep_the_other_games_when_one_game_is_reset', () async {
      // Arrange

      // Act
      final result = await useCase.execute(const ResetProgress(lines));

      // Assert
      expect(result.isSuccess, isTrue);
      final other = valueOf(await progress.load(fit));
      expect(other.bestScore, const Optional.of(Score(90)));
    });

    test('should_succeed_when_the_game_has_no_progress', () async {
      // Arrange
      progress.saved.clear();

      // Act
      final result = await useCase.execute(const ResetProgress(lines));

      // Assert
      expect(result.isSuccess, isTrue);
    });

    test('should_answer_the_failure_when_the_device_cannot_write', () async {
      // Arrange
      const storageDown = AppError.storageUnavailable();
      progress.deleteFailure = storageDown;

      // Act
      final result = await useCase.execute(const ResetProgress(lines));

      // Assert
      expect(errorOf(result), storageDown);
      expect(progress.saved.keys, contains(lines));
    });

    test('should_reset_without_reading_when_progress_is_unreadable', () async {
      // Arrange
      progress.loadFailure = const AppError(
        'unreadable-data',
        'The saved progress cannot be read.',
      );

      // Act
      final result = await useCase.execute(const ResetProgress(lines));

      // Assert
      expect(result.isSuccess, isTrue);
      expect(progress.saved.keys, isNot(contains(lines)));
    });

    test('should_be_equal_when_commands_have_the_same_game', () {
      // Arrange
      const first = ResetProgress(lines);
      const same = ResetProgress(lines);

      // Act
      final equal = first == same;

      // Assert
      expect(equal, isTrue);
      expect(first.hashCode, same.hashCode);
    });

    test('should_not_be_equal_when_commands_have_other_games', () {
      // Arrange
      const first = ResetProgress(lines);
      const other = ResetProgress(fit);

      // Act
      final equal = first == other;

      // Assert
      expect(equal, isFalse);
    });

    test('should_write_the_game_id_when_command_is_printed', () {
      // Arrange
      const command = ResetProgress(lines);

      // Act
      final text = command.toString();

      // Assert
      expect(text, 'ResetProgress(hexa-lines)');
    });
  });
}
