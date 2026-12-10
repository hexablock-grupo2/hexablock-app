import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_common/hexa_common.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

void main() {
  group('AppError', () {
    test('should_be_equal_when_code_and_message_match', () {
      // Arrange
      const a = AppError('network', 'offline');
      const b = AppError('network', 'offline');

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('should_differ_when_codes_differ', () {
      // Arrange
      const a = AppError('network', 'offline');
      const b = AppError('storage', 'offline');

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isFalse);
    });

    test('should_use_the_rejection_code_when_built_from_a_rejection', () {
      // Arrange
      const reason = RejectionReason('cell-taken');

      // Act
      final error = AppError.rejected(reason);

      // Assert
      expect(error.code, 'cell-taken');
    });

    test('should_name_the_code_when_written_as_text', () {
      // Arrange
      const error = AppError.noActiveGame();

      // Act
      final text = error.toString();

      // Assert
      expect(text, contains('no-active-game'));
    });
  });

  group('UserSettings', () {
    test('should_start_unmuted_and_following_the_device_when_defaults', () {
      // Arrange
      const settings = UserSettings.defaults();

      // Act
      final language = settings.language;

      // Assert
      expect(language.isPresent, isFalse);
      expect(settings.soundMuted, isFalse);
      expect(settings.musicMuted, isFalse);
    });

    test('should_change_only_one_field_when_a_copy_is_made', () {
      // Arrange
      const settings = UserSettings.defaults();

      // Act
      final copy = settings.withMusicMuted(true);

      // Assert
      expect(copy.musicMuted, isTrue);
      expect(copy.soundMuted, isFalse);
      expect(copy == settings, isFalse);
    });

    test('should_be_equal_when_every_field_matches', () {
      // Arrange
      const a = UserSettings(
        language: Optional.of('es'),
        soundMuted: true,
        musicMuted: false,
      );
      const b = UserSettings(
        language: Optional.of('es'),
        soundMuted: true,
        musicMuted: false,
      );

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isTrue);
      expect(a.hashCode, b.hashCode);
      expect(a.toString(), contains('sound muted: true'));
    });
  });

  group('AuthTokens', () {
    test('should_not_show_the_tokens_when_written_as_text', () {
      // Arrange
      const tokens = AuthTokens(
        accessToken: 'secret-access',
        refreshToken: 'secret-refresh',
      );

      // Act
      final text = tokens.toString();

      // Assert
      expect(text, isNot(contains('secret')));
    });

    test('should_be_equal_when_both_tokens_match', () {
      // Arrange
      const a = AuthTokens(accessToken: 'a', refreshToken: 'r');
      const b = AuthTokens(accessToken: 'a', refreshToken: 'r');

      // Act
      final equal = a == b;

      // Assert
      expect(equal, isTrue);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('level and leaderboard values', () {
    test('should_be_equal_when_every_field_matches', () {
      // Arrange
      const ref = LevelRef(levelId: LevelId('l1'), order: 1);
      const slot = LevelSlot(
        levelId: LevelId('l1'),
        order: 1,
        unlocked: true,
        completed: false,
        stars: 0,
      );
      const entry = LeaderboardEntry(rank: 1, player: 'ana', score: 10);

      // Act
      final sameRef = ref == const LevelRef(levelId: LevelId('l1'), order: 1);
      final sameSlot =
          slot ==
          const LevelSlot(
            levelId: LevelId('l1'),
            order: 1,
            unlocked: true,
            completed: false,
            stars: 0,
          );
      final sameEntry =
          entry == const LeaderboardEntry(rank: 1, player: 'ana', score: 10);

      // Assert
      expect(sameRef && sameSlot && sameEntry, isTrue);
      expect(ref.toString(), contains('l1'));
      expect(slot.toString(), contains('unlocked: true'));
      expect(entry.toString(), contains('ana'));
    });
  });
}
