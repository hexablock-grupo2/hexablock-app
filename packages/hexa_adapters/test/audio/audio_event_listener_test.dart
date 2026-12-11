import 'package:hexa_adapters/hexa_adapters.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import 'recording_sound_player.dart';

final class _UnknownEvent extends GameEvent {
  const _UnknownEvent();

  @override
  String name() => 'something-new';
}

void main() {
  late RecordingSoundPlayer effects;
  late AudioFacade audio;

  setUp(() {
    effects = RecordingSoundPlayer();
    audio = AudioFacade(music: RecordingSoundPlayer(), effects: effects);
  });

  // Every event the table voices, with the sound id each one must play. The
  // events of Hexa Sort and Hexa Merge are voiced by their animations, and
  // the end of the game by the screen.
  final expected = <(GameEvent, String)>[
    (const PiecePlaced(3), 'place'),
    (LineCleared(const [], 4), 'complete'),
    (const FitPiecePlaced(PieceId(1)), 'fit-place'),
    (const FitPieceRemoved(PieceId(1)), 'fit-remove'),
    (const MoveWasRejected(RejectionReason('blocked')), 'rejected'),
  ];

  group('default sounds', () {
    for (final (event, sound) in expected) {
      test('should_play_${sound}_sound_when_${event.name()}_happens', () async {
        // Arrange
        final listener = AudioEventListener(audio);

        // Act
        listener.onEvent(event);
        await Future<void>.value();

        // Assert
        expect(effects.calls, ['play:$sound']);
      });
    }

    test(
      'should_have_a_sound_for_every_event_when_default_sounds_are_read',
      () {
        // Arrange
        final names = expected.map((row) => row.$1.name()).toSet();

        // Act
        final mapped = AudioEventListener.defaultSounds.keys.toSet();

        // Assert
        expect(mapped, names);
      },
    );
  });

  group('mapping', () {
    test('should_play_nothing_when_event_has_no_sound', () async {
      // Arrange
      final listener = AudioEventListener(audio);

      // Act
      listener.onEvent(const _UnknownEvent());
      await Future<void>.value();

      // Assert
      expect(effects.calls, isEmpty);
    });

    test('should_play_nothing_when_the_game_ends', () async {
      // Arrange
      final listener = AudioEventListener(audio);

      // Act
      listener
        ..onEvent(const GameOver(GameOutcome.victory))
        ..onEvent(const GameOver(GameOutcome.defeat));
      await Future<void>.value();

      // Assert
      expect(effects.calls, isEmpty);
    });

    test('should_play_configured_sound_when_table_is_given', () async {
      // Arrange
      final listener = AudioEventListener(audio, const {
        'something-new': 'boom',
      });

      // Act
      listener.onEvent(const _UnknownEvent());
      await Future<void>.value();

      // Assert
      expect(effects.calls, ['play:boom']);
    });

    test('should_play_nothing_when_sound_muted_and_event_happens', () async {
      // Arrange
      final listener = AudioEventListener(audio);
      await audio.setSoundMuted(true);

      // Act
      listener.onEvent(LineCleared(const [], 1));
      await Future<void>.value();

      // Assert
      expect(effects.calls.where((call) => call.startsWith('play')), isEmpty);
    });

    test('should_not_throw_when_player_fails', () async {
      // Arrange
      final failing = AudioFacade(
        music: RecordingSoundPlayer(),
        effects: FailingSoundPlayer(),
      );
      final listener = AudioEventListener(failing);

      // Act
      void act() => listener.onEvent(const PiecePlaced(3));

      // Assert: no error here, and none reaches the zone afterwards.
      expect(act, returnsNormally);
      await Future<void>.delayed(Duration.zero);
    });
  });
}
